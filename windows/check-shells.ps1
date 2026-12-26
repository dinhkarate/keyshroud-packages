# Runs the installed keyshroud.exe by name from cmd, Windows PowerShell and Git Bash, with no
# Node.js on PATH. Used by the workflows, after an installation by the current user.
param([Parameter(Mandatory)][string]$Version)
$ErrorActionPreference = 'Stop'
$bin = "$env:LOCALAPPDATA\Programs\keyshroud\bin"
$oldPath = $env:Path
try {
  # This process started before the installation: add the new PATH entry, drop every Node.js.
  $dirs = $env:Path -split ';' | Where-Object {
    $dir = $_.Trim('"')
    $dir -and -not (@('node.exe', 'node.cmd', 'node.bat') | Where-Object { Test-Path -LiteralPath ([IO.Path]::Combine($dir, $_)) })
  }
  $env:Path = (@($bin) + $dirs) -join ';'
  if (Get-Command node -ErrorAction SilentlyContinue) { throw "node is still on PATH" }

  function Confirm-Output($shell, $got) {
    if ($LASTEXITCODE) { throw "${shell}: keyshroud exited $LASTEXITCODE" }
    if (($got -join "`n").Trim() -ne $Version) { throw "${shell}: keyshroud --version printed '$got'" }
    Write-Host "${shell}: $got"
  }
  Confirm-Output 'cmd' (cmd /d /c 'keyshroud --version')
  Confirm-Output 'PowerShell' (powershell -NoProfile -Command 'keyshroud --version; exit $LASTEXITCODE')
  $bash = "$env:ProgramFiles\Git\bin\bash.exe"
  Confirm-Output 'Git Bash' (& $bash -c 'if command -v node >/dev/null; then exit 9; fi; keyshroud --version')
} finally {
  $env:Path = $oldPath
}
