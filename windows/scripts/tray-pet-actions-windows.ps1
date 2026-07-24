function Open-DreamSkinPetManager {
  $manager = New-DreamSkinPetManager
  $refresh = {
    $selectedPath = if ($manager.Pets.SelectedIndex -ge 0 -and $null -ne $manager.Pets.Tag) {
      "$($manager.Pets.Tag[$manager.Pets.SelectedIndex])"
    } else { $null }
    $active = Get-DreamSkinActivePet -StateRoot $StateRoot
    $activeId = if ($null -ne $active) { "$($active.Pet.id)" } else { $null }
    $manager.ActiveName.Text = if ($activeId) { "当前：$($active.Pet.name)" } else { '当前：无宠物' }
    $paths = [System.Collections.ArrayList]::new()
    $manager.Pets.BeginUpdate()
    try {
      $manager.Pets.Items.Clear()
      foreach ($pet in @(Get-DreamSkinSavedPets -StateRoot $StateRoot -SkipImageMetadata)) {
        [void]$manager.Pets.Items.Add("$($pet.Name)")
        [void]$paths.Add("$($pet.Path)")
        if (($selectedPath -and $pet.Path -ieq $selectedPath) -or (-not $selectedPath -and $pet.Id -ceq $activeId)) {
          $manager.Pets.SelectedIndex = $manager.Pets.Items.Count - 1
        }
      }
      $manager.Pets.Tag = $paths
    } finally { $manager.Pets.EndUpdate() }
    $manager.Use.Enabled = $manager.Pets.SelectedIndex -ge 0
    $manager.Disable.Enabled = $null -ne $active
  }.GetNewClosure()
  $useSelected = {
    if ($manager.Pets.SelectedIndex -lt 0 -or $null -eq $manager.Pets.Tag) { return }
    $selectedPath = "$($manager.Pets.Tag[$manager.Pets.SelectedIndex])"
    $active = Use-DreamSkinSavedPet -PetDirectory $selectedPath -StateRoot $StateRoot
    & $refresh
    $notify.ShowBalloonTip(1800, 'Codex Dream Skin', "宠物已切换：$($active.Pet.name)", [System.Windows.Forms.ToolTipIcon]::Info)
  }.GetNewClosure()
  $manager.ImportAndUse.add_Click({
    $dialog = [System.Windows.Forms.OpenFileDialog]::new()
    $dialog.Title = '导入并启用 Codex 宠物'
    $dialog.Filter = 'Codex 宠物包 (*.codexpet)|*.codexpet'
    $dialog.Multiselect = $false
    try {
      if ($dialog.ShowDialog($manager.Form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $imported = Import-DreamSkinPetPackage -PackagePath $dialog.FileName -StateRoot $StateRoot
        $active = Use-DreamSkinSavedPet -PetDirectory $imported.Directory -StateRoot $StateRoot
        & $refresh
        $notify.ShowBalloonTip(2000, 'Codex Dream Skin', "宠物已导入并启用：$($active.Pet.name)", [System.Windows.Forms.ToolTipIcon]::Info)
      }
    } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
    finally { $dialog.Dispose() }
  }.GetNewClosure())
  $manager.Use.add_Click({ try { & $useSelected } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } }.GetNewClosure())
  $manager.Pets.add_DoubleClick({ try { & $useSelected } catch { Show-DreamSkinTrayError -Message $_.Exception.Message } }.GetNewClosure())
  $manager.Pets.add_SelectedIndexChanged({ $manager.Use.Enabled = $manager.Pets.SelectedIndex -ge 0 }.GetNewClosure())
  $manager.Disable.add_Click({
    try {
      Disable-DreamSkinPet -StateRoot $StateRoot
      & $refresh
      $notify.ShowBalloonTip(1800, 'Codex Dream Skin', 'Codex 宠物已关闭。', [System.Windows.Forms.ToolTipIcon]::Info)
    } catch { Show-DreamSkinTrayError -Message $_.Exception.Message }
  }.GetNewClosure())
  try { & $refresh; [void]$manager.Form.ShowDialog($dashboard.Form) } finally { $manager.Form.Dispose() }
}
