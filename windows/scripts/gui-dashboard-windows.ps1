function New-DreamSkinDashboard {
  $form = [System.Windows.Forms.Form]::new()
  $form.Text = 'Codex Dream Skin'
  $form.Size = [System.Drawing.Size]::new(1040, 680)
  $form.MinimumSize = [System.Drawing.Size]::new(920, 620)
  $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
  $form.BackColor = $DreamSkinGuiTheme.Canvas
  $form.ForeColor = [System.Drawing.Color]::White
  $form.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 9)
  $form.KeyPreview = $true

  $header = [System.Windows.Forms.Panel]::new()
  $header.Dock = [System.Windows.Forms.DockStyle]::Top
  $header.Height = $DreamSkinGuiTheme.HeaderHeight
  $header.Padding = [System.Windows.Forms.Padding]::new($DreamSkinGuiTheme.ContentPadding, 20, $DreamSkinGuiTheme.ContentPadding, 12)
  $header.BackColor = $DreamSkinGuiTheme.Header
  [void]$form.Controls.Add($header)

  $title = New-DreamSkinGuiLabel -Text 'Codex Dream Skin' -Size 17 -Style Bold -Color ([System.Drawing.Color]::White)
  $title.Location = [System.Drawing.Point]::new(28, 18)
  [void]$header.Controls.Add($title)
  $subtitle = New-DreamSkinGuiLabel -Text '主题控制中心 · 不修改官方安装包' -Size 9 -Color $DreamSkinGuiTheme.TextMuted
  $subtitle.Location = [System.Drawing.Point]::new(30, 55)
  [void]$header.Controls.Add($subtitle)

  $status = New-DreamSkinGuiLabel -Text '正在读取状态…' -Size 9 -Style Bold -Color $DreamSkinGuiTheme.Success
  $status.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
  $status.AutoSize = $false
  $status.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
  $status.BackColor = $DreamSkinGuiTheme.SuccessSurface
  $status.Size = [System.Drawing.Size]::new(220, 34)
  $status.Location = [System.Drawing.Point]::new(786, 29)
  [void]$header.Controls.Add($status)
  $petManager = New-DreamSkinGuiButton -Text 'Codex 宠物' -Width 130
  $petManager.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right
  $petManager.Location = [System.Drawing.Point]::new(636, 26)
  [void]$header.Controls.Add($petManager)

  $body = [System.Windows.Forms.Panel]::new()
  $body.Dock = [System.Windows.Forms.DockStyle]::Fill
  $body.Padding = [System.Windows.Forms.Padding]::new($DreamSkinGuiTheme.ContentPadding, 24, $DreamSkinGuiTheme.ContentPadding, 18)
  [void]$form.Controls.Add($body)
  $body.BringToFront()

  $layout = [System.Windows.Forms.TableLayoutPanel]::new()
  $layout.Dock = [System.Windows.Forms.DockStyle]::Fill
  $layout.Margin = [System.Windows.Forms.Padding]::new(0)
  $layout.Padding = [System.Windows.Forms.Padding]::new(0)
  $layout.ColumnCount = 2
  $layout.RowCount = 1
  [void]$layout.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Percent, 100))
  [void]$layout.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Absolute, 300))
  [void]$layout.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::Percent, 100))
  [void]$body.Controls.Add($layout)

  $themePanel = [System.Windows.Forms.Panel]::new()
  $themePanel.Dock = [System.Windows.Forms.DockStyle]::Fill
  $themePanel.Margin = [System.Windows.Forms.Padding]::new(0)
  $themePanel.Padding = [System.Windows.Forms.Padding]::new(20, 0, 0, 0)
  [void]$layout.Controls.Add($themePanel, 1, 0)

  $themeHeader = [System.Windows.Forms.Panel]::new()
  $themeHeader.Dock = [System.Windows.Forms.DockStyle]::Top
  $themeHeader.Height = 58
  [void]$themePanel.Controls.Add($themeHeader)
  $themeTitle = New-DreamSkinGuiLabel -Text '已保存主题' -Size 11 -Style Bold -Color ([System.Drawing.Color]::White)
  $themeTitle.Height = 30
  $themeTitle.AutoSize = $false
  $themeTitle.Location = [System.Drawing.Point]::new(0, 0)
  $themeTitle.Width = 280
  [void]$themeHeader.Controls.Add($themeTitle)

  $themeHint = New-DreamSkinGuiLabel -Text '双击即可切换；也可选中后点击“切换主题”' -Size 8 -Color ([System.Drawing.Color]::FromArgb(132, 139, 158))
  $themeHint.Location = [System.Drawing.Point]::new(0, 30)
  $themeHint.Width = 280
  $themeHint.Height = 28
  $themeHint.AutoSize = $false
  [void]$themeHeader.Controls.Add($themeHint)

  $themeActions = [System.Windows.Forms.FlowLayoutPanel]::new()
  $themeActions.Dock = [System.Windows.Forms.DockStyle]::Bottom
  $themeActions.Height = 108
  $themeActions.Padding = [System.Windows.Forms.Padding]::new(0, 12, 0, 0)
  $themeActions.WrapContents = $true
  $themeActions.BackColor = $form.BackColor
  [void]$themePanel.Controls.Add($themeActions)

  $useTheme = New-DreamSkinGuiButton -Text '切换主题' -Width 125 -Primary $true
  $importThemePackage = New-DreamSkinGuiButton -Text '导入主题包' -Width 125
  $saveTheme = New-DreamSkinGuiButton -Text '保存主题' -Width 125
  $exportThemePackage = New-DreamSkinGuiButton -Text '导出主题包' -Width 125
  $useTheme.Enabled = $false
  $exportThemePackage.Enabled = $false
  [void]$themeActions.Controls.Add($useTheme)
  [void]$themeActions.Controls.Add($importThemePackage)
  [void]$themeActions.Controls.Add($saveTheme)
  [void]$themeActions.Controls.Add($exportThemePackage)

  $themes = [System.Windows.Forms.ListBox]::new()
  $themes.Dock = [System.Windows.Forms.DockStyle]::Fill
  $themes.BackColor = [System.Drawing.Color]::FromArgb(25, 28, 37)
  $themes.ForeColor = [System.Drawing.Color]::FromArgb(229, 232, 240)
  $themes.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
  $themes.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 10)
  $themes.DrawMode = [System.Windows.Forms.DrawMode]::OwnerDrawFixed
  $themes.FormattingEnabled = $true
  $themes.add_Format({
    param($sender, $eventArgs)
    if ($null -ne $eventArgs.ListItem -and $null -ne $eventArgs.ListItem.PSObject.Properties['Name']) {
      $eventArgs.Value = "$($eventArgs.ListItem.Name)"
    }
  })
  $themes.IntegralHeight = $false
  $themes.ItemHeight = 30
  $themes.add_DrawItem({
    param($sender, $eventArgs)
    if ($eventArgs.Index -lt 0) { return }
    $selected = ($eventArgs.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0
    $background = if ($selected) { [System.Drawing.Color]::FromArgb(62, 76, 155) } else { $sender.BackColor }
    $foreground = if ($selected) { [System.Drawing.Color]::White } else { $sender.ForeColor }
    $backgroundBrush = [System.Drawing.SolidBrush]::new($background)
    $textBrush = [System.Drawing.SolidBrush]::new($foreground)
    try {
      $eventArgs.Graphics.FillRectangle($backgroundBrush, $eventArgs.Bounds)
      $textY = $eventArgs.Bounds.Top + [math]::Max(0, [math]::Floor(($eventArgs.Bounds.Height - $sender.Font.Height) / 2))
      $eventArgs.Graphics.DrawString("$($sender.Items[$eventArgs.Index])", $sender.Font, $textBrush, $eventArgs.Bounds.Left + 10, $textY)
      $eventArgs.DrawFocusRectangle()
    } finally {
      $backgroundBrush.Dispose()
      $textBrush.Dispose()
    }
  })
  $themes.TabIndex = 6
  [void]$themePanel.Controls.Add($themes)
  $themes.BringToFront()

  $workspace = [System.Windows.Forms.Panel]::new()
  $workspace.Dock = [System.Windows.Forms.DockStyle]::Fill
  $workspace.Margin = [System.Windows.Forms.Padding]::new(0)
  $workspace.Padding = [System.Windows.Forms.Padding]::new(0, 0, 20, 0)
  [void]$layout.Controls.Add($workspace, 0, 0)

  $previewHeader = [System.Windows.Forms.Panel]::new()
  $previewHeader.Dock = [System.Windows.Forms.DockStyle]::Top
  $previewHeader.Height = 58
  [void]$workspace.Controls.Add($previewHeader)
  $previewHeading = New-DreamSkinGuiLabel -Text '当前主题' -Size 11 -Style Bold -Color ([System.Drawing.Color]::White)
  $previewHeading.Height = 30
  $previewHeading.AutoSize = $false
  $previewHeading.Location = [System.Drawing.Point]::new(0, 0)
  $previewHeading.Width = 400
  [void]$previewHeader.Controls.Add($previewHeading)

  $activeName = New-DreamSkinGuiLabel -Text '读取中…' -Size 9 -Color $DreamSkinGuiTheme.TextMuted
  $activeName.Height = 28
  $activeName.AutoSize = $false
  $activeName.Location = [System.Drawing.Point]::new(0, 30)
  $activeName.Width = 400
  [void]$previewHeader.Controls.Add($activeName)

  $actions = [System.Windows.Forms.FlowLayoutPanel]::new()
  $actions.Dock = [System.Windows.Forms.DockStyle]::Bottom
  $actions.Height = 122
  $actions.Padding = [System.Windows.Forms.Padding]::new(0, 16, 0, 0)
  $actions.WrapContents = $true
  $actions.BackColor = $form.BackColor
  [void]$workspace.Controls.Add($actions)

  $apply = New-DreamSkinGuiButton -Text '应用皮肤' -Primary $true
  $pause = New-DreamSkinGuiButton -Text '暂停皮肤'
  $import = New-DreamSkinGuiButton -Text '导入背景'
  $themeDetails = New-DreamSkinGuiButton -Text '主题细节'
  $openFolder = New-DreamSkinGuiButton -Text '打开素材目录'
  $restore = New-DreamSkinGuiButton -Text '恢复官方外观' -Width 140
  foreach ($button in @($apply, $pause, $import, $themeDetails, $openFolder, $restore)) { [void]$actions.Controls.Add($button) }
  $actions.SetFlowBreak($import, $true)

  $previewFrame = [System.Windows.Forms.Panel]::new()
  $previewFrame.Dock = [System.Windows.Forms.DockStyle]::Fill
  $previewFrame.Padding = [System.Windows.Forms.Padding]::new(1)
  $previewFrame.BackColor = [System.Drawing.Color]::FromArgb(58, 63, 78)
  [void]$workspace.Controls.Add($previewFrame)
  $previewFrame.BringToFront()

  $preview = [System.Windows.Forms.PictureBox]::new()
  $preview.Dock = [System.Windows.Forms.DockStyle]::Fill
  $preview.BackColor = $DreamSkinGuiTheme.Preview
  $preview.SizeMode = [System.Windows.Forms.PictureBoxSizeMode]::Zoom
  $preview.TabStop = $false
  [void]$previewFrame.Controls.Add($preview)

  return [pscustomobject]@{
    Form = $form; Status = $status; ActiveName = $activeName; Preview = $preview; Themes = $themes
    Apply = $apply; Pause = $pause; Import = $import; ThemeDetails = $themeDetails
    OpenFolder = $openFolder; Restore = $restore; PetManager = $petManager
    UseTheme = $useTheme; SaveTheme = $saveTheme
    ImportThemePackage = $importThemePackage; ExportThemePackage = $exportThemePackage
  }
}

function Get-DreamSkinGuiContract {
  param([Parameter(Mandatory = $true)][object]$Dashboard)
  $sampleTheme = [pscustomobject]@{
    appearance = 'auto'
    art = [pscustomobject]@{ safeArea = 'auto'; taskMode = 'auto'; focusX = $null; focusY = $null }
    palette = [pscustomobject]@{}
  }
  $editor = New-DreamSkinThemeEditor -Theme $sampleTheme
  $advancedOptions = @(
    $editor.Appearance.Items.Count, $editor.SafeArea.Items.Count, $editor.TaskMode.Items.Count,
    $editor.FocusX.Maximum, $editor.FocusY.Maximum, $editor.Accent.MaxLength
  )
  $editor.Form.Dispose()
  $sampleSavedTheme = '主题样例'
  return [ordered]@{
    title = $Dashboard.Form.Text
    minimumWidth = $Dashboard.Form.MinimumSize.Width
    minimumHeight = $Dashboard.Form.MinimumSize.Height
    actions = @(
      $Dashboard.Apply.Text, $Dashboard.Pause.Text, $Dashboard.Import.Text, $Dashboard.ThemeDetails.Text,
      $Dashboard.SaveTheme.Text, $Dashboard.UseTheme.Text, $Dashboard.ImportThemePackage.Text,
      $Dashboard.ExportThemePackage.Text, $Dashboard.PetManager.Text, $Dashboard.Restore.Text
    )
    hasThemePreview = ($null -ne $Dashboard.Preview)
    hasSavedThemeList = ($null -ne $Dashboard.Themes)
    savedThemeDisplayText = $Dashboard.Themes.GetItemText($sampleSavedTheme)
    ownerDrawnThemeList = ($Dashboard.Themes.DrawMode -eq [System.Windows.Forms.DrawMode]::OwnerDrawFixed)
    hasAdvancedThemeEditor = ($null -ne $Dashboard.ThemeDetails -and ($advancedOptions -join ',') -ceq '3,5,4,100,100,7')
    hasPetManager = ($null -ne $Dashboard.PetManager)
    keyboardAccessible = $Dashboard.Form.KeyPreview -and $Dashboard.Apply.TabStop
  }
}

