; Cosmo VPN — Inno Setup installer script
; Build: .\scripts\Build-Installer.ps1

#define MyAppName "Cosmo VPN"
#define MyAppVersion "1.1.0"
#define MyAppPublisher "Cosmo VPN"
#define MyAppURL "https://github.com"
#define MyAppExeName "CosmoVPN.bat"

[Setup]
AppId={{A7B3C9D1-E4F2-4A8B-9C0D-1E2F3A4B5C6D}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
LicenseFile=..\LICENSE
OutputDir=..\dist
OutputBaseFilename=CosmoVPN-Setup-{#MyAppVersion}
SetupIconFile=..\assets\icon.ico
UninstallDisplayIcon={app}\assets\icon.ico
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64
ChangesEnvironment=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Shortcuts:"; Flags: checked
Name: "startup"; Description: "Start Cosmo VPN minimized at Windows login"; GroupDescription: "Additional:"; Flags: unchecked

[Files]
Source: "..\dist\staging\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\app\{#MyAppExeName}"; IconFilename: "{app}\assets\icon.ico"
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\app\{#MyAppExeName}"; IconFilename: "{app}\assets\icon.ico"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "CosmoVPN"; ValueData: """{app}\app\{#MyAppExeName}"" -Minimized"; Tasks: startup; Flags: uninsdeletevalue

[Run]
Filename: "{app}\install.ps1"; Parameters: "-Client"; Flags: runhidden waituntilterminated
Filename: "{app}\app\{#MyAppExeName}"; Description: "Launch {#MyAppName}"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{userappdata}\CosmoVPN"

[Code]
procedure InitializeWizard;
begin
  WizardForm.WelcomeLabel2.Caption :=
    'This will install Cosmo VPN on your computer.' + #13#10 + #13#10 +
    'Cosmo VPN is a modern WireGuard client with system tray support, ' +
    'orbital connect animation, and one-click tunnel control.' + #13#10 + #13#10 +
    'WireGuard will be installed if it is not already present.';
end;
