[CmdletBinding()]
param([switch]$BehaviorOnly)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

if ($BehaviorOnly) {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  . (Join-Path $root 'scripts\gui-windows.ps1')
  $dashboard = New-DreamSkinDashboard
  $dashboard.Form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
  $dashboard.Form.Location = [System.Drawing.Point]::new(-32000, -32000)
  $exitState = @{ Value = $false }
  $hiddenCount = @{ Value = 0 }
  Register-DreamSkinHideToTrayBehavior -Dashboard $dashboard `
    -ShouldExit ({ $exitState.Value }.GetNewClosure()) `
    -OnHidden ({ $hiddenCount.Value += 1 }.GetNewClosure())
  try {
    Show-DreamSkinDashboardWindow -Dashboard $dashboard
    $dashboard.Form.WindowState = [System.Windows.Forms.FormWindowState]::Minimized
    [System.Windows.Forms.Application]::DoEvents()
    if ($dashboard.Form.Visible -or $dashboard.Form.ShowInTaskbar) {
      throw 'Minimizing the dashboard did not hide it from the taskbar.'
    }

    Show-DreamSkinDashboardWindow -Dashboard $dashboard
    if (-not $dashboard.Form.Visible -or -not $dashboard.Form.ShowInTaskbar -or
      $dashboard.Form.WindowState -ne [System.Windows.Forms.FormWindowState]::Normal) {
      throw 'The shared tray-reopen path did not restore the dashboard.'
    }

    $dashboard.Form.Close()
    [System.Windows.Forms.Application]::DoEvents()
    if ($dashboard.Form.Visible -or $dashboard.Form.IsDisposed -or $hiddenCount.Value -ne 1) {
      throw 'Closing the dashboard did not cancel disposal and hide to tray.'
    }
    $traySource = [System.IO.File]::ReadAllText((Join-Path $root 'scripts\tray-dream-skin.ps1'))
    if (-not $traySource.Contains('$notify.add_DoubleClick') -or
      -not $traySource.Contains('Show-DreamSkinDashboardWindow -Dashboard $dashboard')) {
      throw 'The notify icon does not invoke the tested dashboard reopen path.'
    }
    Write-Output 'PASS: runtime hide and reopen behavior.'
  } finally {
    $exitState.Value = $true
    $dashboard.Form.Close()
    $dashboard.Form.Dispose()
  }
  exit 0
}

$temporaryRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("codex-dream-skin-gui-$PID-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temporaryRoot | Out-Null
try {
  $output = & powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File `
    (Join-Path $root 'scripts\tray-dream-skin.ps1') -SmokeTest -StateRoot $temporaryRoot
  if ($LASTEXITCODE -ne 0) { throw 'Tray GUI smoke test process failed.' }

  $contract = $output | ConvertFrom-Json
  if ($contract.title -cne 'Codex Dream Skin') { throw 'GUI title is missing.' }
  if ($contract.minimumWidth -lt 840 -or $contract.minimumHeight -lt 560) {
    throw 'GUI minimum size is too small for the control surface.'
  }
  foreach ($requiredAction in @(
    '应用皮肤', '暂停皮肤', '导入背景', '主题细节', '保存主题', '切换主题',
    '导入主题包', '导出主题包', 'Codex 宠物', '恢复官方外观'
  )) {
    if ($contract.actions -notcontains $requiredAction) { throw "GUI action is missing: $requiredAction" }
  }
  if (-not $contract.hasThemePreview -or -not $contract.hasSavedThemeList -or
    -not $contract.hasAdvancedThemeEditor -or -not $contract.hasPetManager -or
    -not $contract.keyboardAccessible) {
    throw 'GUI preview, theme selection, pet manager, or keyboard access contract is incomplete.'
  }
  if ($contract.savedThemeDisplayText -cne '主题样例') {
    throw 'Saved theme names are not rendered in the theme list.'
  }
  if (-not $contract.ownerDrawnThemeList) {
    throw 'Saved theme names do not use the verified owner-draw path.'
  }

  $behaviorOutput = & powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File `
    $PSCommandPath -BehaviorOnly
  if ($LASTEXITCODE -ne 0 -or $behaviorOutput -notcontains 'PASS: runtime hide and reopen behavior.') {
    throw 'Isolated STA tray window behavior test failed.'
  }
  Write-Host 'PASS: tray GUI controls, preview, theme list, and hide-to-tray contract.'
} finally {
  Remove-Item -LiteralPath $temporaryRoot -Recurse -Force -ErrorAction SilentlyContinue
}
