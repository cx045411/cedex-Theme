[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'scripts\common-windows.ps1')
. (Join-Path $root 'scripts\theme-windows.ps1')
$petScript = Join-Path $root 'scripts\pet-windows.ps1'
if (Test-Path -LiteralPath $petScript -PathType Leaf) { . $petScript }
$petPackageScript = Join-Path $root 'scripts\pet-package-windows.ps1'
if (Test-Path -LiteralPath $petPackageScript -PathType Leaf) { . $petPackageScript }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$temporaryRoot = Join-Path ([System.IO.Path]::GetTempPath()) `
  ("codex-dream-skin-pet-$PID-" + [guid]::NewGuid().ToString('N'))

function New-TestPetPackage {
  param(
    [Parameter(Mandatory = $true)][string]$PackagePath,
    [Parameter(Mandatory = $true)][string]$ImagePath,
    [Parameter(Mandatory = $true)][string]$Id,
    [Parameter(Mandatory = $true)][string]$Name,
    [string]$ImageEntry = 'pet.jpg'
  )
  $manifestPath = Join-Path $temporaryRoot ($Id + '-pet.json')
  $manifest = [ordered]@{
    schemaVersion = 1
    id = $Id
    name = $Name
    image = $ImageEntry
    position = 'bottom-right'
    size = 'medium'
    motion = 'float'
  }
  [System.IO.File]::WriteAllText(
    $manifestPath,
    (($manifest | ConvertTo-Json -Depth 4) + "`n"),
    [System.Text.UTF8Encoding]::new($false)
  )
  $archive = [System.IO.Compression.ZipFile]::Open($PackagePath, [System.IO.Compression.ZipArchiveMode]::Create)
  try {
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $manifestPath, 'pet.json')
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $ImagePath, $ImageEntry)
  } finally { $archive.Dispose() }
}

try {
  New-Item -ItemType Directory -Path $temporaryRoot | Out-Null
  $stateRoot = Join-Path $temporaryRoot 'state'
  $imagePath = Join-Path $root 'assets\dream-reference.jpg'
  $packagePath = Join-Path $temporaryRoot 'pocket-fox.codexpet'
  New-TestPetPackage -PackagePath $packagePath -ImagePath $imagePath `
    -Id 'pocket-fox' -Name 'Pocket Fox'

  # Given: a clean local pet store and a valid portable pet package.
  $paths = Initialize-DreamSkinPetStore -StateRoot $stateRoot
  if ((Get-DreamSkinActivePet -StateRoot $stateRoot) -ne $null) {
    throw 'A clean pet store unexpectedly started with an active pet.'
  }

  # When: the package is imported.
  $imported = Import-DreamSkinPetPackage -PackagePath $packagePath -StateRoot $stateRoot

  # Then: it is installed locally without silently changing the active pet.
  $installed = @(Get-DreamSkinSavedPets -StateRoot $stateRoot)
  if ($installed.Count -ne 1 -or $imported.Pet.name -cne 'Pocket Fox' -or
    $imported.Pet.position -cne 'bottom-right' -or $imported.Pet.size -cne 'medium' -or
    $imported.Pet.motion -cne 'float' -or (Get-DreamSkinActivePet -StateRoot $stateRoot) -ne $null) {
    throw 'Pet package import did not preserve the local, non-activating contract.'
  }

  # When: the installed pet is selected.
  $active = Use-DreamSkinSavedPet -PetDirectory $imported.Directory -StateRoot $stateRoot

  # Then: the active pet is a validated copy of the installed package.
  if ($active.Pet.id -cne 'pocket-fox' -or
    (Get-FileHash -LiteralPath $active.ImagePath -Algorithm SHA256).Hash -cne
      (Get-FileHash -LiteralPath $imagePath -Algorithm SHA256).Hash) {
    throw 'An imported pet could not be activated with its original image.'
  }

  # Given: the same ID is already installed.
  $activeHash = (Get-FileHash -LiteralPath $active.ImagePath -Algorithm SHA256).Hash
  $conflictRejected = $false
  try { $null = Import-DreamSkinPetPackage -PackagePath $packagePath -StateRoot $stateRoot } catch {
    $conflictRejected = $true
  }

  # Then: a duplicate package cannot overwrite the library or active pet.
  if (-not $conflictRejected -or @(Get-DreamSkinSavedPets -StateRoot $stateRoot).Count -ne 1 -or
    (Get-FileHash -LiteralPath $active.ImagePath -Algorithm SHA256).Hash -cne $activeHash) {
    throw 'A colliding pet package overwrote existing local state.'
  }

  # Given: a two-entry package references a traversal image name.
  $unsafePackage = Join-Path $temporaryRoot 'unsafe.codexpet'
  New-TestPetPackage -PackagePath $unsafePackage -ImagePath $imagePath `
    -Id 'unsafe-pet' -Name 'Unsafe Pet' -ImageEntry '..\escaped.jpg'

  # When: the unsafe package is imported.
  $unsafeRejected = $false
  try { $null = Import-DreamSkinPetPackage -PackagePath $unsafePackage -StateRoot $stateRoot } catch {
    $unsafeRejected = $true
  }

  # Then: traversal is rejected without changing the active pet or writing outside the store.
  if (-not $unsafeRejected -or (Test-Path -LiteralPath (Join-Path $temporaryRoot 'escaped.jpg')) -or
    (Get-DreamSkinActivePet -StateRoot $stateRoot).Pet.id -cne 'pocket-fox') {
    throw 'Unsafe pet package import escaped or changed the active pet.'
  }

  # When: the user turns the pet off.
  Disable-DreamSkinPet -StateRoot $stateRoot

  # Then: the library remains installed but no active pet is exposed to the injector.
  if ((Get-DreamSkinActivePet -StateRoot $stateRoot) -ne $null -or
    @(Get-DreamSkinSavedPets -StateRoot $stateRoot).Count -ne 1) {
    throw 'Disabling the active pet removed the library or left an active manifest behind.'
  }

  Write-Host 'PASS: pet package import, switching, conflicts, traversal safety, and disable behavior.'
} finally {
  Remove-Item -LiteralPath $temporaryRoot -Recurse -Force -ErrorAction SilentlyContinue
}
