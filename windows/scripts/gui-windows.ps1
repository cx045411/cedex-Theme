function New-DreamSkinGuiButton {
  param(
    [Parameter(Mandatory = $true)][string]$Text,
    [int]$Width = 124,
    [bool]$Primary = $false
  )
  $button = [System.Windows.Forms.Button]::new()
  $button.Text = $Text
  $button.Width = $Width
  $button.Height = 40
  $button.Margin = [System.Windows.Forms.Padding]::new(0, 0, $DreamSkinGuiTheme.ControlGap, $DreamSkinGuiTheme.ControlGap)
  $button.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
  $button.FlatAppearance.BorderSize = 1
  $button.FlatAppearance.BorderColor = if ($Primary) {
    $DreamSkinGuiTheme.PrimaryBorder
  } else { $DreamSkinGuiTheme.Border }
  $button.BackColor = if ($Primary) {
    $DreamSkinGuiTheme.Primary
  } else {
    $DreamSkinGuiTheme.Control
  }
  $button.ForeColor = [System.Drawing.Color]::White
  $button.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 9, [System.Drawing.FontStyle]::Regular)
  $button.Cursor = [System.Windows.Forms.Cursors]::Hand
  $button.TabStop = $true
  $button.AccessibleName = $Text
  $button.add_EnabledChanged({
    if ($button.Enabled) {
      $button.BackColor = if ($Primary) { $DreamSkinGuiTheme.Primary } else { $DreamSkinGuiTheme.Control }
      $button.ForeColor = [System.Drawing.Color]::White
      $button.FlatAppearance.BorderColor = if ($Primary) { $DreamSkinGuiTheme.PrimaryBorder } else { $DreamSkinGuiTheme.Border }
    } else {
      $button.BackColor = $DreamSkinGuiTheme.ControlDisabled
      $button.ForeColor = $DreamSkinGuiTheme.TextDisabled
      $button.FlatAppearance.BorderColor = $DreamSkinGuiTheme.BorderDisabled
    }
  }.GetNewClosure())
  return $button
}

$DreamSkinGuiTheme = [pscustomobject]@{
  Canvas = [System.Drawing.Color]::FromArgb(15, 17, 23)
  Header = [System.Drawing.Color]::FromArgb(20, 23, 31)
  Surface = [System.Drawing.Color]::FromArgb(25, 28, 37)
  Control = [System.Drawing.Color]::FromArgb(35, 39, 49)
  ControlDisabled = [System.Drawing.Color]::FromArgb(35, 38, 47)
  Border = [System.Drawing.Color]::FromArgb(65, 70, 84)
  BorderDisabled = [System.Drawing.Color]::FromArgb(58, 62, 74)
  Primary = [System.Drawing.Color]::FromArgb(76, 92, 210)
  PrimaryBorder = [System.Drawing.Color]::FromArgb(127, 141, 255)
  Selected = [System.Drawing.Color]::FromArgb(62, 76, 155)
  Text = [System.Drawing.Color]::FromArgb(229, 232, 240)
  TextMuted = [System.Drawing.Color]::FromArgb(145, 151, 170)
  TextDisabled = [System.Drawing.Color]::FromArgb(112, 118, 135)
  Success = [System.Drawing.Color]::FromArgb(147, 224, 206)
  SuccessSurface = [System.Drawing.Color]::FromArgb(30, 57, 54)
  Preview = [System.Drawing.Color]::FromArgb(24, 27, 35)
  ContentPadding = 28
  HeaderHeight = 94
  ControlGap = 10
}

function New-DreamSkinGuiLabel {
  param(
    [Parameter(Mandatory = $true)][string]$Text,
    [float]$Size = 9,
    [System.Drawing.FontStyle]$Style = [System.Drawing.FontStyle]::Regular,
    [System.Drawing.Color]$Color = [System.Drawing.Color]::Empty
  )
  $label = [System.Windows.Forms.Label]::new()
  $label.Text = $Text
  $label.AutoSize = $true
  $label.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', $Size, $Style)
  $label.ForeColor = if ($Color.IsEmpty) {
    $DreamSkinGuiTheme.Text
  } else { $Color }
  return $label
}

function New-DreamSkinGuiCombo {
  param([Parameter(Mandatory = $true)][object[]]$Options)
  $combo = [System.Windows.Forms.ComboBox]::new()
  $combo.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
  $combo.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
  $combo.BackColor = $DreamSkinGuiTheme.Control
  $combo.ForeColor = [System.Drawing.Color]::White
  $combo.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 9)
  $combo.DisplayMember = 'Text'
  $combo.ValueMember = 'Value'
  $combo.Width = 255
  foreach ($option in $Options) { [void]$combo.Items.Add($option) }
  return $combo
}

function New-DreamSkinGuiListBox {
  $list = [System.Windows.Forms.ListBox]::new()
  $list.BackColor = $DreamSkinGuiTheme.Surface
  $list.ForeColor = $DreamSkinGuiTheme.Text
  $list.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
  $list.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 10)
  $list.DrawMode = [System.Windows.Forms.DrawMode]::OwnerDrawFixed
  $list.IntegralHeight = $false
  $list.ItemHeight = 30
  $list.add_DrawItem({
    param($sender, $eventArgs)
    if ($eventArgs.Index -lt 0) { return }
    $selected = ($eventArgs.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0
    $background = if ($selected) { $DreamSkinGuiTheme.Selected } else { $sender.BackColor }
    $foreground = if ($selected) { [System.Drawing.Color]::White } else { $sender.ForeColor }
    $backgroundBrush = [System.Drawing.SolidBrush]::new($background)
    $textBrush = [System.Drawing.SolidBrush]::new($foreground)
    try {
      $eventArgs.Graphics.FillRectangle($backgroundBrush, $eventArgs.Bounds)
      $textY = $eventArgs.Bounds.Top + [math]::Max(0, [math]::Floor(($eventArgs.Bounds.Height - $sender.Font.Height) / 2))
      $eventArgs.Graphics.DrawString("$($sender.Items[$eventArgs.Index])", $sender.Font, $textBrush, $eventArgs.Bounds.Left + 10, $textY)
      $eventArgs.DrawFocusRectangle()
    } finally { $backgroundBrush.Dispose(); $textBrush.Dispose() }
  })
  return $list
}

function Show-DreamSkinDashboardWindow {
  param([Parameter(Mandatory = $true)][object]$Dashboard)
  if (-not $Dashboard.Form.Visible) { $Dashboard.Form.Show() }
  $Dashboard.Form.WindowState = [System.Windows.Forms.FormWindowState]::Normal
  $Dashboard.Form.ShowInTaskbar = $true
  $Dashboard.Form.Activate()
}

function Hide-DreamSkinDashboardWindow {
  param([Parameter(Mandatory = $true)][object]$Dashboard)
  $Dashboard.Form.ShowInTaskbar = $false
  $Dashboard.Form.Hide()
}

function Register-DreamSkinHideToTrayBehavior {
  param(
    [Parameter(Mandatory = $true)][object]$Dashboard,
    [Parameter(Mandatory = $true)][scriptblock]$ShouldExit,
    [scriptblock]$OnHidden = {}
  )
  # Capture the implementation itself so event closures keep working when this
  # file is dot-sourced from a nested script scope (for example, run-tests.ps1).
  $hideDashboard = ${function:Hide-DreamSkinDashboardWindow}
  $Dashboard.Form.add_FormClosing({
    param($sender, $eventArgs)
    if (-not (& $ShouldExit) -and $eventArgs.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing) {
      $eventArgs.Cancel = $true
      & $hideDashboard -Dashboard $Dashboard
      & $OnHidden
    }
  }.GetNewClosure())
  $Dashboard.Form.add_Resize({
    if ($Dashboard.Form.WindowState -eq [System.Windows.Forms.FormWindowState]::Minimized) {
      & $hideDashboard -Dashboard $Dashboard
    }
  }.GetNewClosure())
  $Dashboard.Form.add_KeyDown({
    param($sender, $eventArgs)
    if ($eventArgs.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
      & $hideDashboard -Dashboard $Dashboard
    }
  }.GetNewClosure())
}

function Set-DreamSkinGuiPreview {
  param(
    [Parameter(Mandatory = $true)][System.Windows.Forms.PictureBox]$PictureBox,
    [AllowNull()][string]$ImagePath
  )
  $previous = $PictureBox.Image
  $PictureBox.Image = $null
  if ($null -ne $previous) { $previous.Dispose() }
  if (-not $ImagePath -or -not (Test-Path -LiteralPath $ImagePath -PathType Leaf)) { return }
  $stream = [System.IO.File]::Open($ImagePath, 'Open', 'Read', 'ReadWrite')
  try {
    $source = [System.Drawing.Image]::FromStream($stream)
    try { $PictureBox.Image = [System.Drawing.Bitmap]::new($source) } finally { $source.Dispose() }
  } finally { $stream.Dispose() }
}

. (Join-Path $PSScriptRoot 'gui-theme-editor-windows.ps1')
. (Join-Path $PSScriptRoot 'gui-pet-windows.ps1')
. (Join-Path $PSScriptRoot 'gui-dashboard-windows.ps1')
