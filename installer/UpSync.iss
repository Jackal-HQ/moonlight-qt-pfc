; UpSync Inno Setup Installer Script
; Build with: iscc installer\UpSync.iss
; Requires Inno Setup 6+ from https://jrsoftware.org/isinfo.php

#define AppName      "UpSync"
#define AppVersion   "1.0.1"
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
// Three sequential in-wizard document pages (EULA → ToS → Privacy Policy).
// Each page embeds the RTF directly in a scrollable viewer so no external
// program is launched.  The Next/Accept button is disabled until the user
// ticks the per-document acceptance checkbox.
// -----------------------------------------------------------------------

var
  EulaPage, TosPage, PPPage: TWizardPage;
  EulaViewer, TosViewer, PPViewer: TRichEditViewer;
  EulaChk, TosChk, PPChk: TNewCheckBox;

// Re-evaluate whether Next should be enabled for whichever doc page is active.
procedure SyncNextButton;
var
  ID: Integer;
begin
  ID := WizardForm.CurPageID;
  if ID = EulaPage.ID then
    WizardForm.NextButton.Enabled := EulaChk.Checked
  else if ID = TosPage.ID then
    WizardForm.NextButton.Enabled := TosChk.Checked
  else if ID = PPPage.ID then
    WizardForm.NextButton.Enabled := PPChk.Checked;
end;

procedure AnyChkClick(Sender: TObject);
begin
  SyncNextButton;
end;

// Load an RTF file into a viewer.  The file must already be extracted.
procedure LoadRTF(Viewer: TRichEditViewer; const FileName: String);
var
  TmpPath: String;
  Content: AnsiString;
begin
  TmpPath := ExpandConstant('{tmp}\') + FileName;
  if not FileExists(TmpPath) then
    ExtractTemporaryFile(FileName);
  if LoadStringFromFile(TmpPath, Content) then
    Viewer.RTFText := String(Content);
end;

procedure InitializeWizard;
begin
  // ── EULA ──────────────────────────────────────────────────────────────
  EulaPage := CreateCustomPage(wpWelcome,
    'End User License Agreement',
    'Read the agreement below.  You must accept it to continue.');

  EulaViewer := TRichEditViewer.Create(EulaPage);
  EulaViewer.Left        := 0;
  EulaViewer.Top         := 0;
  EulaViewer.Width       := EulaPage.SurfaceWidth;
  EulaViewer.Height      := EulaPage.SurfaceHeight - 36;
  EulaViewer.ScrollBars  := ssVertical;
  EulaViewer.ReadOnly    := True;
  EulaViewer.Parent      := EulaPage.Surface;
  LoadRTF(EulaViewer, 'EULA.rtf');

  EulaChk          := TNewCheckBox.Create(EulaPage);
  EulaChk.Caption  := 'I have read and agree to the End User License Agreement';
  EulaChk.Left     := 0;
  EulaChk.Top      := EulaPage.SurfaceHeight - 28;
  EulaChk.Width    := EulaPage.SurfaceWidth;
  EulaChk.Height   := 24;
  EulaChk.Checked  := False;
  EulaChk.OnClick  := @AnyChkClick;
  EulaChk.Parent   := EulaPage.Surface;

  // ── Terms of Service ──────────────────────────────────────────────────
  TosPage := CreateCustomPage(EulaPage.ID,
    'Terms of Service',
    'Read the agreement below.  You must accept it to continue.');

  TosViewer := TRichEditViewer.Create(TosPage);
  TosViewer.Left        := 0;
  TosViewer.Top         := 0;
  TosViewer.Width       := TosPage.SurfaceWidth;
  TosViewer.Height      := TosPage.SurfaceHeight - 36;
  TosViewer.ScrollBars  := ssVertical;
  TosViewer.ReadOnly    := True;
  TosViewer.Parent      := TosPage.Surface;
  LoadRTF(TosViewer, 'ToS.rtf');

  TosChk          := TNewCheckBox.Create(TosPage);
  TosChk.Caption  := 'I have read and agree to the Terms of Service';
  TosChk.Left     := 0;
  TosChk.Top      := TosPage.SurfaceHeight - 28;
  TosChk.Width    := TosPage.SurfaceWidth;
  TosChk.Height   := 24;
  TosChk.Checked  := False;
  TosChk.OnClick  := @AnyChkClick;
  TosChk.Parent   := TosPage.Surface;

  // ── Privacy Policy ────────────────────────────────────────────────────
  PPPage := CreateCustomPage(TosPage.ID,
    'Privacy Policy',
    'Read the agreement below.  You must accept it to continue.');

  PPViewer := TRichEditViewer.Create(PPPage);
  PPViewer.Left        := 0;
  PPViewer.Top         := 0;
  PPViewer.Width       := PPPage.SurfaceWidth;
  PPViewer.Height      := PPPage.SurfaceHeight - 36;
  PPViewer.ScrollBars  := ssVertical;
  PPViewer.ReadOnly    := True;
  PPViewer.Parent      := PPPage.Surface;
  LoadRTF(PPViewer, 'PrivacyPolicy.rtf');

  PPChk          := TNewCheckBox.Create(PPPage);
  PPChk.Caption  := 'I have read and agree to the Privacy Policy';
  PPChk.Left     := 0;
  PPChk.Top      := PPPage.SurfaceHeight - 28;
  PPChk.Width    := PPPage.SurfaceWidth;
  PPChk.Height   := 24;
  PPChk.Checked  := False;
  PPChk.OnClick  := @AnyChkClick;
  PPChk.Parent   := PPPage.Surface;
end;

// Relabel Next → "Accept" on each doc page; restore the default elsewhere.
procedure CurPageChanged(CurPageID: Integer);
var
  OnDocPage: Boolean;
begin
  OnDocPage := (CurPageID = EulaPage.ID) or
               (CurPageID = TosPage.ID)  or
               (CurPageID = PPPage.ID);
  if OnDocPage then
  begin
    WizardForm.NextButton.Caption := 'Accept';
    SyncNextButton;
  end
  else
  begin
    WizardForm.NextButton.Caption := SetupMessage(msgButtonNext);
    WizardForm.NextButton.Enabled := True;
  end;
end;

// Failsafe: block advance if the checkbox is somehow still unchecked.
function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if (CurPageID = EulaPage.ID) and not EulaChk.Checked then
    Result := False
  else if (CurPageID = TosPage.ID) and not TosChk.Checked then
    Result := False
  else if (CurPageID = PPPage.ID) and not PPChk.Checked then
    Result := False;

  if not Result then
    MsgBox('You must accept this agreement to continue.', mbError, MB_OK);
end;
