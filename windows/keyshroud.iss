; keyshroud for Windows: keyshroud.exe, the npm package and a Node.js in one executable, on the
; user's PATH. Installs for the current user, without administrator rights, on x64-compatible Windows.
; Build (Inno Setup 6.3 or newer): iscc /DVersion=X.Y.Z windows\keyshroud.iss
; windows\package is what scripts/build-standalone.mjs of keyshroud made: the files as installed.
#ifndef Version
  #error Pass /DVersion=X.Y.Z
#endif

[Setup]
AppId={{6E0B3C0A-6C1B-4E0E-9A57-3D0E4B2C7F51}
AppName=keyshroud
AppVersion={#Version}
AppVerName=keyshroud {#Version}
VersionInfoVersion={#Version}
AppPublisher=dinhkarate
AppPublisherURL=https://keyshroud.dev
AppSupportURL=https://github.com/dinhkarate/keyshroud/issues
DefaultDirName={autopf}\keyshroud
PrivilegesRequired=lowest
; Not ArchitecturesInstallIn64BitMode: Setup continues the uninstall log of 0.16.1 and older, whose
; Setup was a 32-bit one, only in that mode. Nothing here differs between the two.
ArchitecturesAllowed=x64compatible
; What Node.js 26 needs.
MinVersion=10.0
; A running keyshroud.exe is renamed (see [Code]): nothing is asked, closed or killed.
CloseApplications=no
DisableProgramGroupPage=yes
DisableDirPage=yes
DisableReadyPage=yes
LicenseFile=package\LICENSE
SetupIconFile=package\src\keyshroud.ico
UninstallDisplayIcon={app}\src\keyshroud.ico
UninstallDisplayName=keyshroud
OutputDir=out
OutputBaseFilename=keyshroud-{#Version}-setup
Compression=lzma2
SolidCompression=yes
ChangesEnvironment=yes
WizardStyle=modern

[Files]
Source: "package\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[InstallDelete]
; What the installer up to 0.16.1 put there and this one does not. Only when such an install is
; found, so that nothing of the user's is deleted from a directory given with /DIR.
Type: filesandordirs; Name: "{app}\dist"; Check: IsScriptInstall
Type: filesandordirs; Name: "{app}\extensions"; Check: IsScriptInstall
Type: files; Name: "{app}\src\*.ts"; Check: IsScriptInstall
Type: files; Name: "{app}\src\touchid.swift"; Check: IsScriptInstall
Type: files; Name: "{app}\src\keyshroud.icns"; Check: IsScriptInstall
Type: files; Name: "{app}\CHANGELOG.md"; Check: IsScriptInstall
Type: files; Name: "{app}\README.md"; Check: IsScriptInstall
Type: files; Name: "{app}\SECURITY.md"; Check: IsScriptInstall
Type: files; Name: "{app}\bin\keyshroud.cmd"; Check: IsScriptInstall

[UninstallDelete]
Type: files; Name: "{app}\bin\keyshroud-*.old"

[Code]
const
  EnvKey = 'Environment';

var
  ScriptInstall: Boolean;   { the installed version is one of JavaScript files and keyshroud.cmd }
  ExePath, RenamedExe: string;
  Installed: Boolean;

procedure AddToPath(Dir: string);
var
  Paths: string;
begin
  if not RegQueryStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Paths) then
    Paths := '';
  if Pos(';' + Uppercase(Dir) + ';', ';' + Uppercase(Paths) + ';') > 0 then
    exit;
  if (Paths <> '') and (Paths[Length(Paths)] <> ';') then
    Paths := Paths + ';';
  RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Paths + Dir);
end;

procedure RemoveFromPath(Dir: string);
var
  Paths: string;
  P: Integer;
begin
  if not RegQueryStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Paths) then
    exit;
  P := Pos(';' + Uppercase(Dir) + ';', ';' + Uppercase(Paths) + ';');
  if P = 0 then
    exit;
  Delete(Paths, P, Length(Dir) + 1);
  RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Paths);
end;

function IsScriptInstall: Boolean;
begin
  Result := ScriptInstall;
end;

{ Windows cannot overwrite or delete a running executable (an MCP server, a lock timer), but it
  can rename it. The new one then gets the free name. }
function PrepareToInstall(var NeedsRestart: Boolean): string;
var
  Target: string;
  I: Integer;
begin
  Result := '';
  ScriptInstall := FileExists(ExpandConstant('{app}\bin\keyshroud.cmd'));
  ExePath := ExpandConstant('{app}\bin\keyshroud.exe');
  if not FileExists(ExePath) then
    exit;
  I := 0;
  repeat
    I := I + 1;
    Target := ExpandConstant('{app}\bin\keyshroud-') +
      GetDateTimeString('yyyymmddhhnnss', #0, #0) + '-' + IntToStr(I) + '.old';
  until not FileExists(Target);
  if RenameFile(ExePath, Target) then
    RenamedExe := Target
  else
    Result := 'Could not rename ' + ExePath + '. Close the programs that use keyshroud and run Setup again.';
end;

{ Deletes what earlier upgrades renamed. One that is still running cannot be deleted and stays
  until a later upgrade or the uninstall. }
procedure DeleteRenamedExecutables;
var
  Dir: string;
  Found: TFindRec;
begin
  Dir := ExpandConstant('{app}\bin\');
  if FindFirst(Dir + 'keyshroud-*.old', Found) then
  try
    repeat
      DeleteFile(Dir + Found.Name);
    until not FindNext(Found);
  finally
    FindClose(Found);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    Installed := True;
    DeleteRenamedExecutables;
    AddToPath(ExpandConstant('{app}\bin'));
  end;
end;

{ Runs however Setup ends. After a failed or cancelled installation the old executable comes back. }
procedure DeinitializeSetup;
begin
  if Installed or (RenamedExe = '') then
    exit;
  DeleteFile(ExePath);
  if not RenameFile(RenamedExe, ExePath) then
    Log('Could not rename ' + RenamedExe + ' back to ' + ExePath);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    RemoveFromPath(ExpandConstant('{app}\bin'));
end;
