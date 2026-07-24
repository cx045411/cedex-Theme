#define AppName "cedex-Theme"
#define AppVersion "1.1.0"
#define AppPublisher "cedex-Theme"

[Setup]
AppId={{C59BE605-E541-42AF-8619-A2BE7902588B}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://github.com/Fei-Away/Codex-Dream-Skin
AppSupportURL=https://github.com/Fei-Away/Codex-Dream-Skin/issues
DefaultDirName={localappdata}\Programs\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\..\dist
OutputBaseFilename=cedex-Theme
SetupIconFile=cedex-theme.ico
UninstallDisplayIcon={app}\cedex-theme.ico
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=no
RestartApplications=no
VersionInfoVersion={#AppVersion}
VersionInfoCompany={#AppPublisher}
VersionInfoDescription=Codex 主题与宠物管理器
VersionInfoProductName={#AppName}
VersionInfoProductVersion={#AppVersion}

[Languages]
Name: "chinesesimp"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; GroupDescription: "附加快捷方式："; Flags: unchecked

[Files]
Source: "..\assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\scripts\*"; DestDir: "{app}\scripts"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.en.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "cedex-theme.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\cedex-Theme"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File ""{localappdata}\CodexDreamSkin\engine\scripts\tray-dream-skin.ps1"""; WorkingDir: "{localappdata}\CodexDreamSkin\engine"; IconFilename: "{app}\cedex-theme.ico"; Comment: "打开 cedex-Theme 主题与宠物控制中心"
Name: "{autoprograms}\cedex-Theme\启动 Codex"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy RemoteSigned -File ""{localappdata}\CodexDreamSkin\engine\scripts\start-dream-skin.ps1"" -PromptRestart"; WorkingDir: "{localappdata}\CodexDreamSkin\engine"; IconFilename: "{app}\cedex-theme.ico"; Comment: "启动 Codex 并应用主题"
Name: "{autoprograms}\cedex-Theme\恢复官方外观"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy RemoteSigned -File ""{localappdata}\CodexDreamSkin\engine\scripts\restore-dream-skin.ps1"" -RestoreBaseTheme -PromptRestart"; WorkingDir: "{localappdata}\CodexDreamSkin\engine"; IconFilename: "{app}\cedex-theme.ico"; Comment: "恢复 Codex 官方外观"
Name: "{autodesktop}\cedex-Theme"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File ""{localappdata}\CodexDreamSkin\engine\scripts\tray-dream-skin.ps1"""; WorkingDir: "{localappdata}\CodexDreamSkin\engine"; IconFilename: "{app}\cedex-theme.ico"; Comment: "打开 cedex-Theme 主题与宠物控制中心"; Tasks: desktopicon

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File ""{localappdata}\CodexDreamSkin\engine\scripts\tray-dream-skin.ps1"""; WorkingDir: "{localappdata}\CodexDreamSkin\engine"; Description: "启动 cedex-Theme"; Flags: postinstall nowait skipifsilent runhidden

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  PowerShellPath: String;
  InstallScript: String;
  Parameters: String;
begin
  if CurStep <> ssPostInstall then
    Exit;

  PowerShellPath := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  InstallScript := ExpandConstant('{app}\scripts\install-dream-skin.ps1');
  Parameters := '-NoProfile -ExecutionPolicy Bypass -File "' + InstallScript + '" -NoShortcuts';
  WizardForm.StatusLabel.Caption := '正在配置 cedex-Theme，请稍候…';

  if (not Exec(PowerShellPath, Parameters, ExpandConstant('{app}'), SW_HIDE,
      ewWaitUntilTerminated, ResultCode)) or (ResultCode <> 0) then
  begin
    MsgBox('cedex-Theme 配置失败。请确认已关闭 Codex、已安装 Node.js 22 或更高版本，并查看安装日志。',
      mbError, MB_OK);
    RaiseException('cedex-Theme 配置未完成。');
  end;
end;

function InitializeUninstall(): Boolean;
begin
  Result := MsgBox('卸载 cedex-Theme 将关闭正在运行的 Codex，并恢复官方外观。已保存的主题和宠物不会删除。是否继续？',
    mbConfirmation, MB_YESNO) = IDYES;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
  PowerShellPath: String;
  RestoreScript: String;
  Parameters: String;
begin
  if CurUninstallStep <> usUninstall then
    Exit;
  if not FileExists(ExpandConstant('{localappdata}\CodexDreamSkin\config.before-dream-skin.toml')) then
    Exit;

  PowerShellPath := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  RestoreScript := ExpandConstant('{app}\scripts\restore-dream-skin.ps1');
  Parameters := '-NoProfile -ExecutionPolicy Bypass -File "' + RestoreScript +
    '" -RestoreBaseTheme -ForceRestart -NoRelaunch';

  if (not Exec(PowerShellPath, Parameters, ExpandConstant('{app}'), SW_HIDE,
      ewWaitUntilTerminated, ResultCode)) or (ResultCode <> 0) then
    MsgBox('未能自动恢复 Codex 官方外观。你的主题和宠物数据已保留，可从备份手动恢复。',
      mbError, MB_OK);
end;
