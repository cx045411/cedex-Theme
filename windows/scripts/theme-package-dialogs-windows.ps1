function Show-DreamSkinImportThemePackageDialog {
  param(
    [Parameter(Mandatory = $true)][System.Windows.Forms.IWin32Window]$Owner,
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
  )
  $dialog = [System.Windows.Forms.OpenFileDialog]::new()
  $dialog.Title = '导入主题包'
  $dialog.Filter = '主题包 (*.codexskin)|*.codexskin'
  $dialog.Multiselect = $false
  try {
    if ($dialog.ShowDialog($Owner) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
    return Import-DreamSkinThemePackage -PackagePath $dialog.FileName -StateRoot $StateRoot
  } finally { $dialog.Dispose() }
}

function Show-DreamSkinExportThemePackageDialog {
  param(
    [Parameter(Mandatory = $true)][System.Windows.Forms.IWin32Window]$Owner,
    [Parameter(Mandatory = $true)][string]$ThemeDirectory,
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
  )
  $theme = Read-DreamSkinTheme -ThemeDirectory $ThemeDirectory -SkipImageMetadata
  $fileName = "$($theme.Theme.name)"
  foreach ($character in [System.IO.Path]::GetInvalidFileNameChars()) { $fileName = $fileName.Replace("$character", '_') }
  if (-not $fileName.Trim()) { $fileName = 'codex-dream-skin-theme' }
  $dialog = [System.Windows.Forms.SaveFileDialog]::new()
  $dialog.Title = '导出主题包'
  $dialog.Filter = '主题包 (*.codexskin)|*.codexskin'
  $dialog.DefaultExt = 'codexskin'
  $dialog.AddExtension = $true
  $dialog.OverwritePrompt = $true
  $dialog.FileName = $fileName + '.codexskin'
  try {
    if ($dialog.ShowDialog($Owner) -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
    return Export-DreamSkinThemePackage -ThemeDirectory $ThemeDirectory `
      -PackagePath $dialog.FileName -StateRoot $StateRoot
  } finally { $dialog.Dispose() }
}
