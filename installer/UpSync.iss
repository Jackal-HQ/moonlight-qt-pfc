; UpSync Inno Setup Installer Script
; Build with: iscc installer\UpSync.iss
; Requires Inno Setup 6+ from https://jrsoftware.org/isinfo.php

#define AppName      "UpSync"
#define AppVersion   "6.1.1"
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
; LicenseFile is handled via a custom acceptance page in [Code] below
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

; Legal documents — bundled in the installer and extracted to {tmp} on demand
Source: "EULA.rtf";          DestDir: "{tmp}"; Flags: dontcopy
Source: "ToS.rtf";           DestDir: "{tmp}"; Flags: dontcopy
Source: "PrivacyPolicy.rtf"; DestDir: "{tmp}"; Flags: dontcopy

[Icons]
Name: "{group}\{#AppName}";          Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppExeName}"
Name: "{group}\Uninstall {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}";    Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent

[Code]
// -----------------------------------------------------------------------
// Custom license acceptance page
// The three RTF documents are bundled inside the installer and extracted
// to {tmp} the first time the user opens them.
// -----------------------------------------------------------------------

var
  LicensePage: TWizardPage;
  ChkAccept:   TNewCheckBox;

// Extract a bundled RTF (once) and open it in the default viewer.
procedure OpenDocument(const FileName: String);
var
  TmpPath:   String;
  ErrorCode: Integer;
begin
  TmpPath := ExpandConstant('{tmp}\') + FileName;
  if not FileExists(TmpPath) then
    ExtractTemporaryFile(FileName);
  ShellExec('open', TmpPath, '', '', SW_SHOWNORMAL, ewNoWait, ErrorCode);
end;

// Open the document whose filename is stored in the label's Hint property.
procedure LinkClick(Sender: TObject);
begin
  OpenDocument(TNewStaticText(Sender).Hint);
end;

// Helper: create a blue underlined clickable label.
procedure AddLink(Page: TWizardPage; const Caption, URL: String; Top: Integer);
var
  Lbl: TNewStaticText;
begin
  Lbl          := TNewStaticText.Create(Page);
  Lbl.Caption  := Caption;
  Lbl.Hint     := URL;
  Lbl.Font.Color := clBlue;
  Lbl.Font.Style := [fsUnderline];
  Lbl.Cursor   := crHand;
  Lbl.Left     := 0;
  Lbl.Top      := Top;
  Lbl.AutoSize := True;
  Lbl.OnClick  := @LinkClick;
  Lbl.Parent   := Page.Surface;
end;

// Helper: create a wrapped static-text label and return its bottom Y.
function AddLabel(Page: TWizardPage; const Caption: String; Top: Integer;
                  Bold: Boolean): Integer;
var
  Lbl: TNewStaticText;
begin
  Lbl           := TNewStaticText.Create(Page);
  Lbl.Caption   := Caption;
  Lbl.Left      := 0;
  Lbl.Top       := Top;
  Lbl.Width     := Page.SurfaceWidth;
  Lbl.WordWrap  := True;
  if Bold then
    Lbl.Font.Style := [fsBold];
  Lbl.Parent    := Page.Surface;  // triggers height calculation
  Result        := Lbl.Top + Lbl.Height;
end;

procedure ChkAcceptClick(Sender: TObject);
begin
  WizardForm.NextButton.Enabled := ChkAccept.Checked;
end;

procedure InitializeWizard;
var
  Y: Integer;
begin
  LicensePage := CreateCustomPage(wpWelcome, 'License Agreement', '');
  Y := 0;

  // "This software is licensed, not sold."
  Y := AddLabel(LicensePage,
        'This software is licensed, not sold.',
        Y, True) + 10;

  // Agreement paragraph
  Y := AddLabel(LicensePage,
        'By installing or using RealitySync, you agree to be bound by the ' +
        'End User License Agreement, Terms of Service, and Privacy Policy ' +
        'of Preference Consulting Inc.',
        Y, False) + 8;

  // Disclaimer
  Y := AddLabel(LicensePage,
        'If you do not agree to these terms, do not install or use this software.',
        Y, False) + 14;

  // "View full documents:" header
  Y := AddLabel(LicensePage, 'View full documents:', Y, False) + 6;

  // Clickable document links — Hint holds the filename extracted to {tmp}
  AddLink(LicensePage, 'End User License Agreement', 'EULA.rtf', Y);
  Y := Y + 20;
  AddLink(LicensePage, 'Terms of Service', 'ToS.rtf', Y);
  Y := Y + 20;
  AddLink(LicensePage, 'Privacy Policy',   'PrivacyPolicy.rtf', Y);
  Y := Y + 26;

  // Acceptance checkbox — gates the Next/Accept button
  ChkAccept          := TNewCheckBox.Create(LicensePage);
  ChkAccept.Caption  := 'I agree to the End User License Agreement, Terms of Service, and Privacy Policy';
  ChkAccept.Left     := 0;
  ChkAccept.Top      := Y;
  ChkAccept.Width    := LicensePage.SurfaceWidth;
  ChkAccept.Height   := 32;
  ChkAccept.Checked  := False;
  ChkAccept.OnClick  := @ChkAcceptClick;
  ChkAccept.Parent   := LicensePage.Surface;
end;

// Relabel Next→"Accept and Continue" on the license page; restore elsewhere.
procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = LicensePage.ID then
  begin
    WizardForm.NextButton.Caption := 'Accept and Continue';
    WizardForm.NextButton.Enabled := ChkAccept.Checked;
  end
  else
  begin
    WizardForm.NextButton.Caption := SetupMessage(msgButtonNext);
    WizardForm.NextButton.Enabled := True;
  end;
end;

// Block advance unless the checkbox is ticked.
function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = LicensePage.ID then
  begin
    if not ChkAccept.Checked then
    begin
      MsgBox('You must agree to the license terms before continuing.',
             mbError, MB_OK);
      Result := False;
    end;
  end;
end;
