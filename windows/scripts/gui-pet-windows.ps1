function New-DreamSkinPetManager {
  $form = [System.Windows.Forms.Form]::new()
  $form.Text = 'Codex 宠物'
  $form.Size = [System.Drawing.Size]::new(600, 500)
  $form.MinimumSize = $form.Size
  $form.MaximumSize = $form.Size
  $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
  $form.MaximizeBox = $false
  $form.MinimizeBox = $false
  $form.ShowInTaskbar = $false
  $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterParent
  $form.BackColor = $DreamSkinGuiTheme.Canvas
  $form.ForeColor = [System.Drawing.Color]::White
  $form.Font = [System.Drawing.Font]::new('Microsoft YaHei UI', 9)
  $form.KeyPreview = $true

  $header = [System.Windows.Forms.Panel]::new()
  $header.Dock = [System.Windows.Forms.DockStyle]::Top
  $header.Height = 110
  $header.Padding = [System.Windows.Forms.Padding]::new($DreamSkinGuiTheme.ContentPadding, 20, $DreamSkinGuiTheme.ContentPadding, 12)
  $header.BackColor = $DreamSkinGuiTheme.Header
  [void]$form.Controls.Add($header)

  $title = New-DreamSkinGuiLabel -Text 'Codex 宠物' -Size 16 -Style Bold -Color ([System.Drawing.Color]::White)
  $title.Location = [System.Drawing.Point]::new(28, 18)
  [void]$header.Controls.Add($title)
  $hint = New-DreamSkinGuiLabel -Text '导入本地 .codexpet，立即启用或随时切换。' -Size 8 -Color $DreamSkinGuiTheme.TextMuted
  $hint.Location = [System.Drawing.Point]::new(30, 54)
  [void]$header.Controls.Add($hint)
  $activeName = New-DreamSkinGuiLabel -Text '当前：无宠物' -Size 9 -Style Bold -Color $DreamSkinGuiTheme.Success
  $activeName.Location = [System.Drawing.Point]::new(30, 80)
  [void]$header.Controls.Add($activeName)

  $body = [System.Windows.Forms.Panel]::new()
  $body.Dock = [System.Windows.Forms.DockStyle]::Fill
  $body.Padding = [System.Windows.Forms.Padding]::new($DreamSkinGuiTheme.ContentPadding, 22, $DreamSkinGuiTheme.ContentPadding, 20)
  [void]$form.Controls.Add($body)
  $body.BringToFront()

  $actions = [System.Windows.Forms.FlowLayoutPanel]::new()
  $actions.Dock = [System.Windows.Forms.DockStyle]::Bottom
  $actions.Height = 58
  $actions.Padding = [System.Windows.Forms.Padding]::new(0, 12, 0, 0)
  $actions.WrapContents = $false
  $actions.BackColor = $form.BackColor
  [void]$body.Controls.Add($actions)

  $importAndUse = New-DreamSkinGuiButton -Text '导入并启用' -Width 150 -Primary $true
  $use = New-DreamSkinGuiButton -Text '切换宠物' -Width 140
  $disable = New-DreamSkinGuiButton -Text '关闭宠物' -Width 130
  $use.Enabled = $false
  [void]$actions.Controls.Add($importAndUse)
  [void]$actions.Controls.Add($use)
  [void]$actions.Controls.Add($disable)

  $pets = New-DreamSkinGuiListBox
  $pets.Dock = [System.Windows.Forms.DockStyle]::Fill
  $pets.TabIndex = 1
  [void]$body.Controls.Add($pets)
  $pets.BringToFront()

  $form.add_KeyDown({
    param($sender, $eventArgs)
    if ($eventArgs.KeyCode -eq [System.Windows.Forms.Keys]::Escape) { $form.Close() }
  }.GetNewClosure())
  return [pscustomobject]@{
    Form = $form
    ActiveName = $activeName
    Pets = $pets
    ImportAndUse = $importAndUse
    Use = $use
    Disable = $disable
  }
}
