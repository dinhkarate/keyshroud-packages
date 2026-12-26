# Tests a freshly built installer on a throwaway Windows runner: upgrade from 0.16.1, use without
# Node.js, upgrades that fail, upgrade while keyshroud runs, uninstall. It installs for the current user.
param(
  [Parameter(Mandatory)][string]$Setup,
  [Parameter(Mandatory)][string]$Version,
  [Parameter(Mandatory)][string]$SmokeTest   # test/standalone-smoke.mjs of keyshroud
)
$ErrorActionPreference = 'Stop'
$app = "$env:LOCALAPPDATA\Programs\keyshroud"
$bin = "$app\bin"
$exe = "$bin\keyshroud.exe"
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{6E0B3C0A-6C1B-4E0E-9A57-3D0E4B2C7F51}_is1'
$node = (Get-Command node -CommandType Application | Select-Object -First 1).Source

function Install($file) {
  $log = [IO.Path]::GetTempFileName()
  $p = Start-Process -Wait -PassThru $file -ArgumentList '/SP-', '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=`"$log`""
  if ($p.ExitCode) { Get-Content $log | Write-Host; throw "$file exited $($p.ExitCode)" }
}
function Confirm-Version {
  $got = & $exe --version
  if ($LASTEXITCODE -or $got -ne $Version) { throw "keyshroud --version printed '$got' (exit $LASTEXITCODE)" }
}
# Setup cannot replace the last file it installs: it gives up and undoes what it did.
function Start-FailingSetup($file) {
  $held = [IO.File]::Open("$app\src\keyshroud.ico", 'Open', 'Read', 'None')
  try {
    $p = Start-Process -Wait -PassThru $file -ArgumentList '/SP-', '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'
    if (-not $p.ExitCode) { throw "$file did not fail" }
    Write-Host "Setup gave up with exit code $($p.ExitCode)"
  } finally { $held.Dispose() }
}
function Get-Renamed { @(Get-ChildItem $bin -Filter 'keyshroud-*.old') }

Write-Host '== install 0.16.1, then this version over it'
$previous = "$env:RUNNER_TEMP\keyshroud-0.16.1-setup.exe"
Invoke-WebRequest -UseBasicParsing 'https://github.com/dinhkarate/keyshroud-packages/releases/download/v0.16.1/keyshroud-0.16.1-setup.exe' -OutFile $previous
if ((Get-FileHash $previous -Algorithm SHA256).Hash -ne 'E0260A3F1D5EC9F9547DBBF0F13E73A13760D3044C948836B36071AE571453EC') { throw 'the 0.16.1 installer has another hash' }
Install (Resolve-Path $previous).Path
if (-not (Test-Path "$bin\keyshroud.cmd")) { throw '0.16.1 did not install' }
Write-Host '== an upgrade that fails leaves 0.16.1 working'
Start-FailingSetup (Resolve-Path $Setup).Path
if (Test-Path $exe) { throw 'the failed upgrade left keyshroud.exe' }
& "$bin\keyshroud.cmd" status
if ($LASTEXITCODE) { throw "keyshroud.cmd exited $LASTEXITCODE after a failed upgrade" }
Write-Host '== and one that does not replaces it'
Install (Resolve-Path $Setup).Path

$files = Get-ChildItem $app -Recurse -File | ForEach-Object { $_.FullName.Substring($app.Length + 1) }
$uninstallers = @($files -match '^unins\d{3}\.exe$')
if ($uninstallers.Count -ne 1) { throw "expected one uninstaller, found: $uninstallers" }
$got = ($files -notmatch '^unins\d{3}\.(exe|dat|msg)$' | Sort-Object) -join ', '
$want = ('bin\keyshroud.exe', 'LICENSE', 'LICENSE-node.txt', 'package.json', 'skills\keyshroud\SKILL.md', 'src\keyshroud.ico' | Sort-Object) -join ', '
if ($got -ne $want) { throw "installed files: $got" }
$dirs = (Get-ChildItem $app -Recurse -Directory | ForEach-Object { $_.FullName.Substring($app.Length + 1) } | Sort-Object) -join ', '
if ($dirs -ne 'bin, skills, skills\keyshroud, src') { throw "installed directories: $dirs" }
if ([Environment]::GetEnvironmentVariable('Path', 'User') -notlike "*$bin*") { throw "the user PATH does not hold $bin" }

Write-Host '== without Node.js'
& "$PSScriptRoot\check-shells.ps1" -Version $Version
$oldPath = $env:Path
try {
  $env:Path = ($env:Path -split ';' | Where-Object { $_ -and -not (Test-Path -LiteralPath ([IO.Path]::Combine($_.Trim('"'), 'node.exe'))) }) -join ';'
  if (Get-Command node -ErrorAction SilentlyContinue) { throw 'node is still on PATH' }
  Confirm-Version
  & $exe | Out-Null
  if ($LASTEXITCODE) { throw "keyshroud without arguments exited $LASTEXITCODE" }
  & $exe status
  if ($LASTEXITCODE) { throw "keyshroud status exited $LASTEXITCODE" }
  & $node $SmokeTest $exe
  if ($LASTEXITCODE) { throw "the smoke test exited $LASTEXITCODE" }
} finally {
  $env:Path = $oldPath
}

Write-Host '== an upgrade that fails leaves this version working'
Start-FailingSetup (Resolve-Path $Setup).Path
Confirm-Version
if ((Get-Renamed).Count) { throw "the failed upgrade left: $(Get-Renamed)" }

Write-Host '== upgrade while keyshroud mcp runs'
$psi = [Diagnostics.ProcessStartInfo]::new($exe, 'mcp')
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true   # an open pipe: the server waits for requests
$psi.RedirectStandardOutput = $true
$mcp = [Diagnostics.Process]::Start($psi)
try {
  Start-Sleep -Seconds 5
  if ($mcp.HasExited) { throw "keyshroud mcp exited $($mcp.ExitCode)" }
  Install (Resolve-Path $Setup).Path
  if ($mcp.HasExited) { throw 'the upgrade ended keyshroud mcp' }
  if ((Get-Renamed).Count -ne 1) { throw "expected the running executable under another name: $(Get-Renamed)" }
  Confirm-Version
} finally {
  if (-not $mcp.HasExited) { $mcp.Kill(); $mcp.WaitForExit() }
}
Install (Resolve-Path $Setup).Path
if ((Get-Renamed).Count) { throw "the next upgrade left: $(Get-Renamed)" }

Write-Host '== uninstall'
Set-Content "$bin\keyshroud-test-1.old" 'a leftover of an earlier upgrade'
$uninstaller = (Get-ItemProperty -LiteralPath $uninstallKey).UninstallString.Trim('"')
$p = Start-Process -Wait -PassThru $uninstaller -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'
if ($p.ExitCode) { throw "uninstall exited $($p.ExitCode)" }
# The uninstaller removes itself and then the directory a moment after it exits.
for ($i = 0; $i -lt 30 -and (Test-Path $app); $i++) { Start-Sleep -Seconds 1 }
if (Test-Path $app) { throw "uninstall left: $((Get-ChildItem $app -Recurse -Force).FullName)" }
if ([Environment]::GetEnvironmentVariable('Path', 'User') -like "*$bin*") { throw 'uninstall left the PATH entry' }
if (Test-Path -LiteralPath $uninstallKey) { throw 'uninstall left the uninstall key' }
