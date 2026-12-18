; keyshroud for Windows: the files of the npm package plus a keyshroud.cmd on the user's PATH.
; Installs for the current user, without administrator rights. Node.js is not included.
; Build: iscc /DVersion=X.Y.Z windows\keyshroud.iss   (windows\package holds the unpacked npm tarball)
#ifndef Version
  #error Pass /DVersion=X.Y.Z
#endif

[Setup]
AppId={{6E0B3C0A-6C1B-4E0E-9A57-3D0E4B2C7F51}
AppName=keyshroud
AppVersion={#Version}
AppVerName=keyshroud {#Version}
AppPublisher=dinhkarate
AppPublisherURL=https://keyshroud.dev
AppSupportURL=https://github.com/dinhkarate/keyshroud/issues
DefaultDirName={autopf}\keyshroud
PrivilegesRequired=lowest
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
Source: "package\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
Source: "keyshroud.cmd"; DestDir: "{app}\bin"; Flags: ignoreversion

[Code]
const
  EnvKey = 'Environment';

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

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    AddToPath(ExpandConstant('{app}\bin'));
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    RemoveFromPath(ExpandConstant('{app}\bin'));
end;
