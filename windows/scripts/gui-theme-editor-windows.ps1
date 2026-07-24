function New-DreamSkinThemeEditor {
  param([Parameter(Mandatory = $true)][object]$Theme)
  $form = [System.Windows.Forms.Form]::new()
  $form.Text = '主题细节'
  $form.Size = [System.Drawing.Size]::new(560, 560)
  $form.MinimumSize = $form.Size
  $form.MaximumSize = $form.Size
  $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
  $form.MaximizeBox = $false
  $form.SizeGripStyle = [System.Windows.Forms.SizeGripStyle]::Hide
  $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterParent
  $form.BackColor = [System.Drawing.Color]::FromArgb(20, 23, 31)
  $form.ForeColor = [System.Drawing.Color]::White
  $form.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 9)

  $title = New-DreamSkinGuiLabel -Text '调整皮肤的视觉行为' -Size 15 -Style Bold -Color ([System.Drawing.Color]::White)
  $title.Location = [System.Drawing.Point]::new(28, 22)
  [void]$form.Controls.Add($title)
  $hint = New-DreamSkinGuiLabel -Text '这些参数会写入 theme.json，并由 Codex 内的主题渲染器直接读取。' -Size 8 -Color ([System.Drawing.Color]::FromArgb(145, 151, 170))
  $hint.Location = [System.Drawing.Point]::new(30, 58)
  [void]$form.Controls.Add($hint)

  $appearance = New-DreamSkinGuiCombo -Options @(
    [pscustomobject]@{ Text = '自动（跟随 Codex）'; Value = 'auto' },
    [pscustomobject]@{ Text = '浅色外观'; Value = 'light' },
    [pscustomobject]@{ Text = '深色外观'; Value = 'dark' }
  )
  $safeArea = New-DreamSkinGuiCombo -Options @(
    [pscustomobject]@{ Text = '自动分析'; Value = 'auto' },
    [pscustomobject]@{ Text = '左侧留白'; Value = 'left' },
    [pscustomobject]@{ Text = '中央留白'; Value = 'center' },
    [pscustomobject]@{ Text = '右侧留白'; Value = 'right' },
    [pscustomobject]@{ Text = '不保留安全区'; Value = 'none' }
  )
  $taskMode = New-DreamSkinGuiCombo -Options @(
    [pscustomobject]@{ Text = '自动选择'; Value = 'auto' },
    [pscustomobject]@{ Text = '环境氛围（低干扰）'; Value = 'ambient' },
    [pscustomobject]@{ Text = '顶部横幅'; Value = 'banner' },
    [pscustomobject]@{ Text = '任务页不显示背景'; Value = 'off' }
  )
  $appearance.Location = [System.Drawing.Point]::new(238, 102)
  $safeArea.Location = [System.Drawing.Point]::new(238, 152)
  $taskMode.Location = [System.Drawing.Point]::new(238, 202)
  [void]$form.Controls.Add($appearance)
  [void]$form.Controls.Add($safeArea)
  [void]$form.Controls.Add($taskMode)

  foreach ($descriptor in @(
    @{ Text = '明暗外观'; Y = 106 }, @{ Text = '文字安全区'; Y = 156 }, @{ Text = '任务页背景模式'; Y = 206 }
  )) {
    $label = New-DreamSkinGuiLabel -Text $descriptor.Text -Size 9 -Color ([System.Drawing.Color]::FromArgb(204, 208, 221))
    $label.Location = [System.Drawing.Point]::new(30, $descriptor.Y)
    [void]$form.Controls.Add($label)
  }

  $autoFocus = [System.Windows.Forms.CheckBox]::new()
  $autoFocus.Text = '自动分析画面焦点'
  $autoFocus.AutoSize = $true
  $autoFocus.Location = [System.Drawing.Point]::new(30, 263)
  $autoFocus.ForeColor = [System.Drawing.Color]::FromArgb(204, 208, 221)
  [void]$form.Controls.Add($autoFocus)

  $focusX = [System.Windows.Forms.TrackBar]::new()
  $focusY = [System.Windows.Forms.TrackBar]::new()
  foreach ($slider in @($focusX, $focusY)) {
    $slider.Minimum = 0
    $slider.Maximum = 100
    $slider.TickFrequency = 10
    $slider.TickStyle = [System.Windows.Forms.TickStyle]::None
    $slider.Width = 255
    $slider.Height = 42
    [void]$form.Controls.Add($slider)
  }
  $focusX.Location = [System.Drawing.Point]::new(238, 300)
  $focusY.Location = [System.Drawing.Point]::new(238, 350)
  $focusXLabel = New-DreamSkinGuiLabel -Text '水平焦点 50%' -Size 9
  $focusYLabel = New-DreamSkinGuiLabel -Text '垂直焦点 50%' -Size 9
  $focusXLabel.Location = [System.Drawing.Point]::new(30, 308)
  $focusYLabel.Location = [System.Drawing.Point]::new(30, 358)
  [void]$form.Controls.Add($focusXLabel)
  [void]$form.Controls.Add($focusYLabel)

  $accentLabel = New-DreamSkinGuiLabel -Text '强调色' -Size 9
  $accentLabel.Location = [System.Drawing.Point]::new(30, 414)
  [void]$form.Controls.Add($accentLabel)
  $accent = [System.Windows.Forms.TextBox]::new()
  $accent.Location = [System.Drawing.Point]::new(238, 409)
  $accent.Width = 145
  $accent.MaxLength = 7
  $accent.BackColor = [System.Drawing.Color]::FromArgb(35, 39, 49)
  $accent.ForeColor = [System.Drawing.Color]::White
  $accent.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
  [void]$form.Controls.Add($accent)
  $pickAccent = New-DreamSkinGuiButton -Text '选择颜色' -Width 100
  $pickAccent.Height = 30
  $pickAccent.Location = [System.Drawing.Point]::new(393, 405)
  [void]$form.Controls.Add($pickAccent)

  $save = New-DreamSkinGuiButton -Text '保存并应用' -Width 130 -Primary $true
  $save.Location = [System.Drawing.Point]::new(363, 470)
  $cancel = New-DreamSkinGuiButton -Text '取消' -Width 100
  $cancel.Location = [System.Drawing.Point]::new(253, 470)
  $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
  [void]$form.Controls.Add($save)
  [void]$form.Controls.Add($cancel)
  $form.CancelButton = $cancel

  $currentAppearance = if ($Theme.appearance) { "$($Theme.appearance)" } else { 'auto' }
  $currentSafeArea = if ($Theme.art.safeArea) { "$($Theme.art.safeArea)" } else { 'auto' }
  $currentTaskMode = if ($Theme.art.taskMode) { "$($Theme.art.taskMode)" } else { 'auto' }
  foreach ($pair in @(@($appearance, $currentAppearance), @($safeArea, $currentSafeArea), @($taskMode, $currentTaskMode))) {
    for ($index = 0; $index -lt $pair[0].Items.Count; $index += 1) {
      if ($pair[0].Items[$index].Value -ceq $pair[1]) { $pair[0].SelectedIndex = $index; break }
    }
  }
  $hasFocus = $null -ne $Theme.art.focusX -and $null -ne $Theme.art.focusY
  $autoFocus.Checked = -not $hasFocus
  $focusX.Value = if ($hasFocus) { [int][math]::Round([double]$Theme.art.focusX * 100) } else { 50 }
  $focusY.Value = if ($hasFocus) { [int][math]::Round([double]$Theme.art.focusY * 100) } else { 50 }
  $focusXLabel.Text = "水平焦点 $($focusX.Value)%"
  $focusYLabel.Text = "垂直焦点 $($focusY.Value)%"
  $focusX.Enabled = $hasFocus
  $focusY.Enabled = $hasFocus
  $accent.Text = if ($Theme.palette.accent) { "$($Theme.palette.accent)" } else { '' }
  return [pscustomobject]@{
    Form = $form; Appearance = $appearance; SafeArea = $safeArea; TaskMode = $taskMode
    AutoFocus = $autoFocus; FocusX = $focusX; FocusY = $focusY; FocusXLabel = $focusXLabel
    FocusYLabel = $focusYLabel; Accent = $accent; PickAccent = $pickAccent; Save = $save
  }
}
