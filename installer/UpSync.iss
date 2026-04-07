; UpSync Inno Setup Installer Script
; Build with: iscc installer\UpSync.iss
; Requires Inno Setup 6+ from https://jrsoftware.org/isinfo.php

#define AppName      "UpSync"
#define AppVersion   "6.1.0"
#define AppPublisher "UpSync"
#define AppExeName   "UpSync.exe"
#define DeployDir    "..\build\deploy-x64-release"

[Setup]
AppId={{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\Preference Consulting\{#AppName}
DefaultGroupName={#AppName}
OutputDir=..\build\installer-x64-release
OutputBaseFilename=UpSyncSetup-{#AppVersion}
SetupIconFile=..\app\moonlight.ico
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
ArchitecturesAllowed=x64compatible
WizardStyle=modern
PrivilegesRequired=admin
DisableProgramGroupPage=yes
LicenseFile=EULA.rtf
; Do NOT create portable.dat — installed version stores settings in user profile

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Additional icons:"

[Files]
; Main executable
Source: "{#DeployDir}\{#AppExeName}";           DestDir: "{app}"; Flags: ignoreversion

; Root-level DLLs and data files (excludes portable.dat intentionally)
Source: "{#DeployDir}\*.dll";                   DestDir: "{app}"; Flags: ignoreversion
Source: "{#DeployDir}\gamecontrollerdb.txt";    DestDir: "{app}"; Flags: ignoreversion

; Qt plugin subdirectories
Source: "{#DeployDir}\iconengines\*";           DestDir: "{app}\iconengines";           Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#DeployDir}\imageformats\*";          DestDir: "{app}\imageformats";          Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#DeployDir}\networkinformation\*";    DestDir: "{app}\networkinformation";    Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#DeployDir}\platforms\*";             DestDir: "{app}\platforms";             Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#DeployDir}\styles\*";                DestDir: "{app}\styles";                Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#DeployDir}\tls\*";                   DestDir: "{app}\tls";                   Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#DeployDir}\translations\*";          DestDir: "{app}\translations";          Flags: ignoreversion recursesubdirs createallsubdirs

; QML modules (large tree — recurse fully)
Source: "{#DeployDir}\qml\*";                   DestDir: "{app}\qml";                   Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}";          Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppExeName}"
Name: "{group}\Uninstall {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}";    Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent
