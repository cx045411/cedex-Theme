  function Update-DreamSkinDashboard {
    $paused = Test-DreamSkinPaused -StateRoot $StateRoot
    $state = $null
    try { $state = Read-DreamSkinState -Path $paths.State } catch {}
    $active = $null
    try { $active = Read-DreamSkinTheme -ThemeDirectory $paths.Active -SkipImageMetadata } catch {}

    if ($paused) {
      $dashboard.Status.Text = '已暂停 · 托盘仍在运行'
      $dashboard.Status.BackColor = [System.Drawing.Color]::FromArgb(69, 55, 33)
      $dashboard.Status.ForeColor = [System.Drawing.Color]::FromArgb(245, 201, 126)
      $dashboard.Pause.Text = '继续显示'
    } elseif ($null -ne $state) {
      $dashboard.Status.Text = '皮肤运行中 · 端口 ' + $Port
      $dashboard.Status.BackColor = [System.Drawing.Color]::FromArgb(30, 57, 54)
      $dashboard.Status.ForeColor = [System.Drawing.Color]::FromArgb(147, 224, 206)
      $dashboard.Pause.Text = '暂停皮肤'
    } else {
      $dashboard.Status.Text = '等待启动 Codex'
      $dashboard.Status.BackColor = [System.Drawing.Color]::FromArgb(43, 47, 59)
      $dashboard.Status.ForeColor = [System.Drawing.Color]::FromArgb(190, 195, 209)
      $dashboard.Pause.Text = '暂停皮肤'
    }

    if ($null -ne $active -and $null -ne $active.Theme) {
      $dashboard.ActiveName.Text = if ($active.Theme.name) { "$($active.Theme.name)" } else { '当前自定义主题' }
      Set-DreamSkinGuiPreview -PictureBox $dashboard.Preview -ImagePath $active.ImagePath
    } else {
      $dashboard.ActiveName.Text = '尚未载入主题'
      Set-DreamSkinGuiPreview -PictureBox $dashboard.Preview -ImagePath $null
    }

    $selectedPath = Get-DreamSkinSelectedThemePath
    $themePaths = [System.Collections.ArrayList]::new()
    [void]$dashboard.Themes.Handle
    $dashboard.Themes.BeginUpdate()
    try {
      $dashboard.Themes.Items.Clear()
      $dashboard.Themes.DisplayMember = ''
      foreach ($saved in @(Get-DreamSkinSavedThemes -StateRoot $StateRoot -SkipImageMetadata)) {
        [void]$dashboard.Themes.Items.Add("$($saved.Name)")
        [void]$themePaths.Add("$($saved.Path)")
        if ($selectedPath -and $saved.Path -ieq $selectedPath) { $dashboard.Themes.SelectedIndex = $dashboard.Themes.Items.Count - 1 }
      }
      $dashboard.Themes.Tag = $themePaths
    } finally { $dashboard.Themes.EndUpdate() }
    $dashboard.UseTheme.Enabled = ($null -ne $dashboard.Themes.SelectedItem)
    $dashboard.ExportThemePackage.Enabled = ($null -ne $dashboard.Themes.SelectedItem)
  }

  function Get-DreamSkinSelectedThemePath {
    $index = $dashboard.Themes.SelectedIndex
    if ($index -lt 0 -or $null -eq $dashboard.Themes.Tag -or $index -ge $dashboard.Themes.Tag.Count) { return $null }
    return "$($dashboard.Themes.Tag[$index])"
  }

  function Import-DreamSkinBackground {
    $dialog = [System.Windows.Forms.OpenFileDialog]::new()
    $dialog.Title = '选择 Codex Dream Skin 背景图'
    $dialog.Filter = 'Image files|*.png;*.jpg;*.jpeg;*.webp|All files|*.*'
    $dialog.Multiselect = $false
    try {
      if ($dialog.ShowDialog($dashboard.Form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $null = Set-DreamSkinActiveTheme -ImagePath $dialog.FileName -Theme $null -StateRoot $StateRoot
        Set-DreamSkinPaused -Paused $false -StateRoot $StateRoot | Out-Null
        Update-DreamSkinDashboard
        $notify.ShowBalloonTip(1800, 'Codex Dream Skin', '背景图已更新。', [System.Windows.Forms.ToolTipIcon]::Info)
      }
    } finally { $dialog.Dispose() }
  }

  function Save-DreamSkinThemeFromGui {
    $name = [Microsoft.VisualBasic.Interaction]::InputBox('输入主题名称：', '保存 Codex Dream Skin 主题', '')
    if ($name.Trim()) {
      $saved = Save-DreamSkinCurrentTheme -Name $name -StateRoot $StateRoot
      Update-DreamSkinDashboard
      $notify.ShowBalloonTip(1800, 'Codex Dream Skin', "已保存：$($saved.Theme.name)", [System.Windows.Forms.ToolTipIcon]::Info)
    }
  }

  function Use-DreamSkinSelectedTheme {
    $selectedPath = Get-DreamSkinSelectedThemePath
    if (-not $selectedPath) { return }
    $selectedName = "$($dashboard.Themes.SelectedItem)"
    $null = Use-DreamSkinSavedTheme -ThemeDirectory $selectedPath -StateRoot $StateRoot
    Set-DreamSkinPaused -Paused $false -StateRoot $StateRoot | Out-Null
    Update-DreamSkinDashboard
    $notify.ShowBalloonTip(1800, 'Codex Dream Skin', "已应用：$selectedName", [System.Windows.Forms.ToolTipIcon]::Info)
  }

  function Import-DreamSkinThemePackageFromGui {
    $imported = Show-DreamSkinImportThemePackageDialog -Owner $dashboard.Form -StateRoot $StateRoot
    if ($null -eq $imported) { return }
    Update-DreamSkinDashboard
    for ($index = 0; $index -lt $dashboard.Themes.Tag.Count; $index++) {
      if ($dashboard.Themes.Tag[$index] -ieq $imported.Directory) { $dashboard.Themes.SelectedIndex = $index; break }
    }
    $notify.ShowBalloonTip(2200, 'Codex Dream Skin', "主题包已导入：$($imported.Theme.name)", [System.Windows.Forms.ToolTipIcon]::Info)
  }

  function Export-DreamSkinSelectedThemePackage {
    $selectedPath = Get-DreamSkinSelectedThemePath
    if (-not $selectedPath) { return }
    $package = Show-DreamSkinExportThemePackageDialog -Owner $dashboard.Form `
      -ThemeDirectory $selectedPath -StateRoot $StateRoot
    if ($package) {
      $notify.ShowBalloonTip(2200, 'Codex Dream Skin', '主题包已导出，可以发送给其他用户导入。', [System.Windows.Forms.ToolTipIcon]::Info)
    }
  }

  function Edit-DreamSkinThemeDetails {
    $active = Read-DreamSkinTheme -ThemeDirectory $paths.Active
    $editor = New-DreamSkinThemeEditor -Theme $active.Theme
    $updateFocusControls = {
      $enabled = -not $editor.AutoFocus.Checked
      $editor.FocusX.Enabled = $enabled
      $editor.FocusY.Enabled = $enabled
      $editor.FocusXLabel.ForeColor = if ($enabled) { [System.Drawing.Color]::FromArgb(204, 208, 221) } else { [System.Drawing.Color]::FromArgb(112, 118, 135) }
      $editor.FocusYLabel.ForeColor = $editor.FocusXLabel.ForeColor
    }
    $editor.AutoFocus.add_CheckedChanged($updateFocusControls)
    $editor.FocusX.add_ValueChanged({ $editor.FocusXLabel.Text = "水平焦点 $($editor.FocusX.Value)%" })
    $editor.FocusY.add_ValueChanged({ $editor.FocusYLabel.Text = "垂直焦点 $($editor.FocusY.Value)%" })
    & $updateFocusControls
    $editor.FocusXLabel.Text = "水平焦点 $($editor.FocusX.Value)%"
    $editor.FocusYLabel.Text = "垂直焦点 $($editor.FocusY.Value)%"
    $editor.PickAccent.add_Click({
      $colorDialog = [System.Windows.Forms.ColorDialog]::new()
      $parsed = [System.Drawing.Color]::Empty
      try { $parsed = [System.Drawing.ColorTranslator]::FromHtml($editor.Accent.Text) } catch {}
      if (-not $parsed.IsEmpty) { $colorDialog.Color = $parsed }
      try {
        if ($colorDialog.ShowDialog($editor.Form) -eq [System.Windows.Forms.DialogResult]::OK) {
          $editor.Accent.Text = '#{0:X2}{1:X2}{2:X2}' -f `
            $colorDialog.Color.R, $colorDialog.Color.G, $colorDialog.Color.B
        }
      } finally { $colorDialog.Dispose() }
    })
    $editor.Save.add_Click({
      try {
        $options = @{
          StateRoot = $StateRoot
          Appearance = $editor.Appearance.SelectedItem.Value
          SafeArea = $editor.SafeArea.SelectedItem.Value
          TaskMode = $editor.TaskMode.SelectedItem.Value
          Accent = $editor.Accent.Text
        }
        if ($editor.AutoFocus.Checked) {
          $options.FocusX = $null
          $options.FocusY = $null
        } else {
          $options.FocusX = [double]$editor.FocusX.Value / 100
          $options.FocusY = [double]$editor.FocusY.Value / 100
        }
        $null = Set-DreamSkinActiveThemeOptions @options
        $editor.Form.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $editor.Form.Close()
      } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
    })
    try {
      if ($editor.Form.ShowDialog($dashboard.Form) -eq [System.Windows.Forms.DialogResult]::OK) {
        Update-DreamSkinDashboard
        $notify.ShowBalloonTip(2200, 'Codex Dream Skin', '主题细节已保存，运行中的皮肤会自动刷新。', [System.Windows.Forms.ToolTipIcon]::Info)
      }
    } finally { $editor.Form.Dispose() }
  }

