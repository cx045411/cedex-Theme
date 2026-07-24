[CmdletBinding()]
param(
  [int]$Port = 9335,
  [switch]$StartHidden,
  [switch]$SmokeTest,
  [ValidatePattern('^[A-Za-z0-9.-]{0,64}$')][string]$InstanceSuffix = '',
  [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic
. (Join-Path $PSScriptRoot 'common-windows.ps1')
. (Join-Path $PSScriptRoot 'theme-windows.ps1')
. (Join-Path $PSScriptRoot 'theme-package-windows.ps1')
. (Join-Path $PSScriptRoot 'pet-windows.ps1')
. (Join-Path $PSScriptRoot 'pet-package-windows.ps1')
. (Join-Path $PSScriptRoot 'gui-windows.ps1')
. (Join-Path $PSScriptRoot 'theme-package-dialogs-windows.ps1')

Assert-DreamSkinPort -Port $Port
$SkillRoot = Split-Path -Parent $PSScriptRoot
$paths = Initialize-DreamSkinThemeStore -SkillRoot $SkillRoot -StateRoot $StateRoot
$petPaths = Initialize-DreamSkinPetStore -StateRoot $StateRoot
$powershell = (Get-Command powershell.exe -ErrorAction Stop).Source
$startScript = Join-Path $PSScriptRoot 'start-dream-skin.ps1'
$restoreScript = Join-Path $PSScriptRoot 'restore-dream-skin.ps1'

$sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$instanceToken = if ($InstanceSuffix) { ".$InstanceSuffix" } else { '' }
$mutexName = if ($SmokeTest) { "Local\CodexDreamSkin.$sid.Smoke.$PID" } else { "Local\CodexDreamSkin.$sid.Tray$instanceToken" }
$mutex = [System.Threading.Mutex]::new($false, $mutexName)
$showEvent = [System.Threading.EventWaitHandle]::new(
  $false, [System.Threading.EventResetMode]::AutoReset, "Local\CodexDreamSkin.$sid.Show$instanceToken"
)
$shownEvent = [System.Threading.EventWaitHandle]::new(
  $false, [System.Threading.EventResetMode]::AutoReset, "Local\CodexDreamSkin.$sid.Shown$instanceToken"
)
$readyEvent = [System.Threading.EventWaitHandle]::new(
  $false, [System.Threading.EventResetMode]::ManualReset, "Local\CodexDreamSkin.$sid.Ready$instanceToken"
)
$acquired = $false
$notify = $null
$dashboard = $null
$showTimer = $null
$exiting = $false

try {
  try { $acquired = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $acquired = $true }
  if (-not $acquired) {
    [void]$showEvent.Set()
    if ($shownEvent.WaitOne(3000)) { exit 0 }
    exit 2
  }

  $dashboard = New-DreamSkinDashboard
  if ($SmokeTest) {
    Get-DreamSkinGuiContract -Dashboard $dashboard | ConvertTo-Json -Compress
    exit 0
  }

  $notify = [System.Windows.Forms.NotifyIcon]::new()
  $notify.Icon = [System.Drawing.SystemIcons]::Application
  $notify.Text = 'Codex Dream Skin'
  $notify.Visible = $true
  $menu = [System.Windows.Forms.ContextMenuStrip]::new()
  $notify.ContextMenuStrip = $menu
  $showTimer = [System.Windows.Forms.Timer]::new()
  $showTimer.Interval = 200
  $showTimer.add_Tick({
    if ($showEvent.WaitOne(0)) {
      try {
        Update-DreamSkinDashboard
        Show-DreamSkinDashboardWindow -Dashboard $dashboard
        [void]$shownEvent.Set()
      } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
    }
  })
  $showTimer.Start()

  function Show-DreamSkinTrayError {
    param([string]$Message)
    [void][System.Windows.Forms.MessageBox]::Show(
      $Message, 'Codex Dream Skin', [System.Windows.Forms.MessageBoxButtons]::OK,
      [System.Windows.Forms.MessageBoxIcon]::Error
    )
  }

  function Start-DreamSkinPowerShell {
    param([Parameter(Mandatory = $true)][string]$Script, [string[]]$Arguments = @())
    $scriptToken = ConvertTo-DreamSkinProcessArgument -Value $Script
    $argumentLine = '-NoProfile -ExecutionPolicy RemoteSigned -File ' + $scriptToken
    if ($Arguments.Count -gt 0) { $argumentLine += ' ' + ($Arguments -join ' ') }
    Start-Process -FilePath $powershell -ArgumentList $argumentLine | Out-Null
  }

  . (Join-Path $PSScriptRoot 'tray-dashboard-actions-windows.ps1')
  . (Join-Path $PSScriptRoot 'tray-pet-actions-windows.ps1')
  function Add-DreamSkinTrayItem {
    param(
      [Parameter(Mandatory = $true)][System.Windows.Forms.ToolStripItemCollection]$Items,
      [Parameter(Mandatory = $true)][string]$Text,
      [AllowNull()][scriptblock]$Action,
      [bool]$Enabled = $true
    )
    $item = [System.Windows.Forms.ToolStripMenuItem]::new($Text)
    $item.Enabled = $Enabled
    if ($null -ne $Action) {
      $item.add_Click({ try { & $Action } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } }.GetNewClosure())
    }
    [void]$Items.Add($item)
    return $item
  }

  function Rebuild-DreamSkinTrayMenu {
    $menu.Items.Clear()
    Update-DreamSkinDashboard
    $paused = Test-DreamSkinPaused -StateRoot $StateRoot
    $active = $null
    try { $active = Read-DreamSkinTheme -ThemeDirectory $paths.Active -SkipImageMetadata } catch {}
    $statusText = if ($paused) { '状态：已暂停' } else { '状态：就绪' }
    if ($null -ne $active -and $active.Theme.name) { $statusText += " · $($active.Theme.name)" }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text $statusText -Action $null -Enabled $false
    [void]$menu.Items.Add([System.Windows.Forms.ToolStripSeparator]::new())
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '打开控制中心' -Action {
      Show-DreamSkinDashboardWindow -Dashboard $dashboard
    }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '应用或重新应用' -Action {
      Set-DreamSkinPaused -Paused $false -StateRoot $StateRoot | Out-Null
      Start-DreamSkinPowerShell -Script $startScript -Arguments @('-Port', "$Port", '-PromptRestart')
      Update-DreamSkinDashboard
    }
    $nextPaused = -not $paused
    $pauseText = if ($paused) { '继续显示皮肤' } else { '暂停皮肤' }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text $pauseText -Action {
      Set-DreamSkinPaused -Paused $nextPaused -StateRoot $StateRoot | Out-Null
      Update-DreamSkinDashboard
    }.GetNewClosure()
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '更换背景图' -Action { Import-DreamSkinBackground }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '导入主题包' -Action { Import-DreamSkinThemePackageFromGui }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '主题细节' -Action { Edit-DreamSkinThemeDetails }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text 'Codex 宠物' -Action { Open-DreamSkinPetManager }
    $savedMenu = [System.Windows.Forms.ToolStripMenuItem]::new('已保存主题')
    foreach ($saved in @(Get-DreamSkinSavedThemes -StateRoot $StateRoot -SkipImageMetadata)) {
      $savedPath = $saved.Path
      $savedName = $saved.Name
      $null = Add-DreamSkinTrayItem -Items $savedMenu.DropDownItems -Text $savedName -Action {
        $null = Use-DreamSkinSavedTheme -ThemeDirectory $savedPath -StateRoot $StateRoot
        Set-DreamSkinPaused -Paused $false -StateRoot $StateRoot | Out-Null
        Update-DreamSkinDashboard
      }.GetNewClosure()
    }
    if ($savedMenu.DropDownItems.Count -eq 0) {
      $null = Add-DreamSkinTrayItem -Items $savedMenu.DropDownItems -Text '暂无已保存主题' -Action $null -Enabled $false
    }
    [void]$menu.Items.Add($savedMenu)
    [void]$menu.Items.Add([System.Windows.Forms.ToolStripSeparator]::new())
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '完全恢复 Codex' -Action {
      Start-DreamSkinPowerShell -Script $restoreScript -Arguments @('-Port', "$Port", '-RestoreBaseTheme', '-PromptRestart')
      $script:exiting = $true
      [System.Windows.Forms.Application]::Exit()
    }
    $null = Add-DreamSkinTrayItem -Items $menu.Items -Text '退出托盘' -Action {
      $script:exiting = $true
      [System.Windows.Forms.Application]::Exit()
    }
  }

  $dashboard.Apply.add_Click({
    try {
      Set-DreamSkinPaused -Paused $false -StateRoot $StateRoot | Out-Null
      Start-DreamSkinPowerShell -Script $startScript -Arguments @('-Port', "$Port", '-PromptRestart')
      Update-DreamSkinDashboard
    } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
  })
  $dashboard.Pause.add_Click({
    try {
      $nextPaused = -not (Test-DreamSkinPaused -StateRoot $StateRoot)
      Set-DreamSkinPaused -Paused $nextPaused -StateRoot $StateRoot | Out-Null
      Update-DreamSkinDashboard
    } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
  })
  $dashboard.Import.add_Click({ try { Import-DreamSkinBackground } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.ThemeDetails.add_Click({ try { Edit-DreamSkinThemeDetails } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.PetManager.add_Click({ try { Open-DreamSkinPetManager } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.SaveTheme.add_Click({ try { Save-DreamSkinThemeFromGui } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.ImportThemePackage.add_Click({ try { Import-DreamSkinThemePackageFromGui } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.ExportThemePackage.add_Click({ try { Export-DreamSkinSelectedThemePackage } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.UseTheme.add_Click({ try { Use-DreamSkinSelectedTheme } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.Themes.add_DoubleClick({ try { Use-DreamSkinSelectedTheme } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } })
  $dashboard.Themes.add_SelectedIndexChanged({
    $hasSelection = ($null -ne $dashboard.Themes.SelectedItem)
    $dashboard.UseTheme.Enabled = $hasSelection
    $dashboard.ExportThemePackage.Enabled = $hasSelection
  })
  $dashboard.OpenFolder.add_Click({ Start-Process -FilePath explorer.exe -ArgumentList @($paths.Images) | Out-Null })
  $dashboard.Restore.add_Click({
    try {
      Start-DreamSkinPowerShell -Script $restoreScript -Arguments @('-Port', "$Port", '-RestoreBaseTheme', '-PromptRestart')
      $script:exiting = $true
      [System.Windows.Forms.Application]::Exit()
    } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
  })
  Register-DreamSkinHideToTrayBehavior -Dashboard $dashboard -ShouldExit { $script:exiting } -OnHidden {
      $notify.ShowBalloonTip(1800, 'Codex Dream Skin', '控制中心已隐藏到系统托盘。', [System.Windows.Forms.ToolTipIcon]::Info)
  }
  $menu.add_Opening({ Rebuild-DreamSkinTrayMenu })
  $notify.add_DoubleClick({
    try { Update-DreamSkinDashboard; Show-DreamSkinDashboardWindow -Dashboard $dashboard }
    catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
  })

  Update-DreamSkinDashboard
  if (-not $StartHidden) { Show-DreamSkinDashboardWindow -Dashboard $dashboard }
  [void]$readyEvent.Set()
  [System.Windows.Forms.Application]::Run()
} finally {
  if ($null -ne $showTimer) { $showTimer.Stop(); $showTimer.Dispose() }
  if ($null -ne $dashboard -and $null -ne $dashboard.Preview.Image) { $dashboard.Preview.Image.Dispose() }
  if ($null -ne $dashboard) { $dashboard.Form.Dispose() }
  if ($null -ne $notify) { $notify.Visible = $false; $notify.Dispose() }
  if ($acquired) { try { $mutex.ReleaseMutex() } catch {} }
  $showEvent.Dispose()
  $shownEvent.Dispose()
  $readyEvent.Dispose()
  $mutex.Dispose()
}
