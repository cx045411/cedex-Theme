[CmdletBinding()]
param(
  [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$windowsRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $OutputDirectory) {
  $OutputDirectory = Join-Path (Split-Path -Parent $windowsRoot) 'dist'
}
. (Join-Path $windowsRoot 'scripts\config-utf8.ps1')
. (Join-Path $windowsRoot 'scripts\common-windows.ps1')
. (Join-Path $windowsRoot 'scripts\theme-windows.ps1')
. (Join-Path $windowsRoot 'scripts\theme-package-windows.ps1')
. (Join-Path $windowsRoot 'scripts\pet-windows.ps1')
. (Join-Path $windowsRoot 'scripts\pet-package-windows.ps1')

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function New-TigaPackage {
  param(
    [Parameter(Mandatory = $true)][string]$ManifestPath,
    [Parameter(Mandatory = $true)][string]$ImagePath,
    [Parameter(Mandatory = $true)][string]$PackagePath,
    [Parameter(Mandatory = $true)][string]$ManifestEntry
  )
  $temporary = "$PackagePath.tmp"
  Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue
  $archive = [System.IO.Compression.ZipFile]::Open($temporary, [System.IO.Compression.ZipArchiveMode]::Create)
  try {
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $archive, $ManifestPath, $ManifestEntry, [System.IO.Compression.CompressionLevel]::Optimal
    )
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $archive, $ImagePath, [System.IO.Path]::GetFileName($ImagePath),
      [System.IO.Compression.CompressionLevel]::Optimal
    )
  } finally { $archive.Dispose() }
  Move-Item -LiteralPath $temporary -Destination $PackagePath -Force
}

[System.IO.Directory]::CreateDirectory([System.IO.Path]::GetFullPath($OutputDirectory)) | Out-Null
$themeDirectory = Join-Path $PSScriptRoot 'theme'
$petDirectory = Join-Path $PSScriptRoot 'pet'
$themePackage = Join-Path $OutputDirectory 'Tiga-Light-of-Hope.codexskin'
$petPackage = Join-Path $OutputDirectory 'Tiga-Light-of-Hope.codexpet'

New-TigaPackage -ManifestPath (Join-Path $themeDirectory 'theme.json') `
  -ImagePath (Join-Path $themeDirectory 'tiga-background.png') `
  -PackagePath $themePackage -ManifestEntry 'theme.json'
New-TigaPackage -ManifestPath (Join-Path $petDirectory 'pet.json') `
  -ImagePath (Join-Path $petDirectory 'tiga-pet.png') `
  -PackagePath $petPackage -ManifestEntry 'pet.json'

$null = Get-DreamSkinThemePackageContent -PackagePath $themePackage
$null = Get-DreamSkinPetPackageContent -PackagePath $petPackage
$validationRoot = Join-Path ([System.IO.Path]::GetTempPath()) `
  ('codex-tiga-package-' + [guid]::NewGuid().ToString('N'))
try {
  $theme = Import-DreamSkinThemePackage -PackagePath $themePackage -StateRoot $validationRoot
  $pet = Import-DreamSkinPetPackage -PackagePath $petPackage -StateRoot $validationRoot
  $null = Use-DreamSkinSavedTheme -ThemeDirectory $theme.Directory -StateRoot $validationRoot
  $null = Use-DreamSkinSavedPet -PetDirectory $pet.Directory -StateRoot $validationRoot
} finally {
  Remove-Item -LiteralPath $validationRoot -Recurse -Force -ErrorAction SilentlyContinue
}

[pscustomobject]@{
  ThemePackage = [System.IO.Path]::GetFullPath($themePackage)
  PetPackage = [System.IO.Path]::GetFullPath($petPackage)
  ThemeSha256 = (Get-FileHash -LiteralPath $themePackage -Algorithm SHA256).Hash
  PetSha256 = (Get-FileHash -LiteralPath $petPackage -Algorithm SHA256).Hash
}
