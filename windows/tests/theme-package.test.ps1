[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'scripts\common-windows.ps1')
. (Join-Path $root 'scripts\theme-windows.ps1')
$packageScript = Join-Path $root 'scripts\theme-package-windows.ps1'
if (Test-Path -LiteralPath $packageScript -PathType Leaf) { . $packageScript }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$temporaryRoot = Join-Path ([System.IO.Path]::GetTempPath()) `
  ("codex-dream-skin-package-$PID-" + [guid]::NewGuid().ToString('N'))

try {
  # Given: a saved local theme with renderer options and a non-ASCII name.
  $sourceState = Join-Path $temporaryRoot 'source-state'
  $sourcePaths = Initialize-DreamSkinThemeStore -SkillRoot $root -StateRoot $sourceState
  $null = Set-DreamSkinActiveThemeOptions -StateRoot $sourceState -Appearance dark `
    -SafeArea right -TaskMode banner -FocusX 0.31 -FocusY 0.68 -Accent '#3456AB'
  $saved = Save-DreamSkinCurrentTheme -Name '便携玫瑰主题' -StateRoot $sourceState
  $saved.Theme | Add-Member -NotePropertyName typography -NotePropertyValue `
    ([pscustomobject]@{ preset = 'cinematic'; tracking = 'wide' }) -Force
  $saved.Theme | Add-Member -NotePropertyName effects -NotePropertyValue `
    ([pscustomobject]@{ surface = 'crystal'; glow = 'accent' }) -Force
  Write-DreamSkinTheme -ThemeDirectory $saved.Directory -Theme $saved.Theme
  $saved = Read-DreamSkinTheme -ThemeDirectory $saved.Directory
  $packagePath = Join-Path $temporaryRoot 'portable-rose.codexskin'

  # When: the selected saved theme is exported.
  $exported = Export-DreamSkinThemePackage -ThemeDirectory $saved.Directory `
    -PackagePath $packagePath -StateRoot $sourceState

  # Then: the package is self-contained and contains only its manifest and image.
  if ($exported -cne $packagePath -or -not (Test-Path -LiteralPath $packagePath -PathType Leaf)) {
    throw 'Theme package export did not create the requested portable file.'
  }
  $archive = [System.IO.Compression.ZipFile]::OpenRead($packagePath)
  try {
    $entryNames = @($archive.Entries | ForEach-Object FullName | Sort-Object)
    if ($entryNames.Count -ne 2 -or $entryNames -notcontains 'theme.json' -or
      $entryNames -notcontains $saved.Theme.image) {
      throw 'Theme package contained files other than theme.json and its referenced image.'
    }
  } finally { $archive.Dispose() }

  # Given: a separate local installation with only the bundled default theme.
  $targetState = Join-Path $temporaryRoot 'target-state'
  $targetPaths = Initialize-DreamSkinThemeStore -SkillRoot $root -StateRoot $targetState
  $beforeImport = @(Get-DreamSkinSavedThemes -StateRoot $targetState)

  # When: that installation imports the package.
  $imported = Import-DreamSkinThemePackage -PackagePath $packagePath -StateRoot $targetState

  # Then: it appears in the local library and can be activated with its options intact.
  $afterImport = @(Get-DreamSkinSavedThemes -StateRoot $targetState)
  if ($beforeImport.Count -ne 1 -or $afterImport.Count -ne 2 -or
    $imported.Theme.name -cne '便携玫瑰主题' -or $imported.Theme.appearance -cne 'dark' -or
    $imported.Theme.art.safeArea -cne 'right' -or $imported.Theme.art.taskMode -cne 'banner' -or
    $imported.Theme.art.focusX -ne 0.31 -or $imported.Theme.art.focusY -ne 0.68 -or
    $imported.Theme.palette.accent -cne '#3456AB' -or
    $imported.Theme.typography.preset -cne 'cinematic' -or
    $imported.Theme.typography.tracking -cne 'wide' -or
    $imported.Theme.effects.surface -cne 'crystal' -or
    $imported.Theme.effects.glow -cne 'accent') {
    throw 'Imported theme package did not preserve its portable renderer contract.'
  }
  $activated = Use-DreamSkinSavedTheme -ThemeDirectory $imported.Directory -StateRoot $targetState
  if ($activated.Theme.name -cne '便携玫瑰主题' -or
    (Get-FileHash -LiteralPath $activated.ImagePath -Algorithm SHA256).Hash -cne
      (Get-FileHash -LiteralPath $saved.ImagePath -Algorithm SHA256).Hash) {
    throw 'Imported theme package could not be activated with its original artwork.'
  }

  # Given: importing the same package would collide with an installed theme ID.
  $themeCount = $afterImport.Count
  $conflictRejected = $false
  try { $null = Import-DreamSkinThemePackage -PackagePath $packagePath -StateRoot $targetState } catch {
    $conflictRejected = $true
  }

  # Then: the existing local library is preserved instead of being overwritten.
  if (-not $conflictRejected -or @(Get-DreamSkinSavedThemes -StateRoot $targetState).Count -ne $themeCount) {
    throw 'A colliding theme package overwrote or duplicated an installed theme.'
  }

  # Given: an archive includes a traversal entry beside an otherwise valid theme.
  $unsafePackage = Join-Path $temporaryRoot 'unsafe.codexskin'
  $unsafeArchive = [System.IO.Compression.ZipFile]::Open(
    $unsafePackage, [System.IO.Compression.ZipArchiveMode]::Create
  )
  try {
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $unsafeArchive, $saved.ThemePath, 'theme.json'
    )
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $unsafeArchive, $saved.ImagePath, $saved.Theme.image
    )
    $escapeEntry = $unsafeArchive.CreateEntry('../escaped.txt')
    $writer = [System.IO.StreamWriter]::new($escapeEntry.Open())
    try { $writer.Write('escape') } finally { $writer.Dispose() }
  } finally { $unsafeArchive.Dispose() }
  $activeHash = (Get-FileHash -LiteralPath $activated.ImagePath -Algorithm SHA256).Hash

  # When: the unsafe package is imported.
  $unsafeRejected = $false
  try { $null = Import-DreamSkinThemePackage -PackagePath $unsafePackage -StateRoot $targetState } catch {
    $unsafeRejected = $true
  }

  # Then: no file escapes and no local theme or active artwork changes.
  if (-not $unsafeRejected -or (Test-Path -LiteralPath (Join-Path $temporaryRoot 'escaped.txt')) -or
    @(Get-DreamSkinSavedThemes -StateRoot $targetState).Count -ne $themeCount -or
    (Get-FileHash -LiteralPath $activated.ImagePath -Algorithm SHA256).Hash -cne $activeHash) {
    throw 'Unsafe theme package import mutated local state or escaped its staging directory.'
  }

  Write-Host 'PASS: portable theme package export, import, activation, conflicts, and traversal safety.'
} finally {
  Remove-Item -LiteralPath $temporaryRoot -Recurse -Force -ErrorAction SilentlyContinue
}
