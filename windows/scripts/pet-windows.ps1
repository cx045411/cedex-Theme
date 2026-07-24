$script:DreamSkinPetImageExtensions = @('.png', '.jpg', '.jpeg', '.webp')

function Get-DreamSkinPetPaths {
  param([string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin'))
  $root = [System.IO.Path]::GetFullPath($StateRoot)
  return [pscustomobject]@{
    Root = $root
    Saved = Join-Path $root 'pets'
    Active = Join-Path $root 'active-pet'
  }
}

function Assert-DreamSkinPetMetadata {
  param([Parameter(Mandatory = $true)][object]$Pet)
  if ($null -eq $Pet -or $Pet -is [string] -or $Pet -is [array]) {
    throw 'Pet metadata must be a JSON object.'
  }
  foreach ($property in $Pet.PSObject.Properties) {
    if ($property.Name -notin @('schemaVersion', 'id', 'name', 'image', 'position', 'size', 'motion')) {
      throw "Unsupported pet metadata field: $($property.Name)"
    }
  }
  if ($Pet.schemaVersion -isnot [System.ValueType] -or $Pet.schemaVersion -is [bool] -or
    $Pet.schemaVersion -ne 1) { throw 'Pet schemaVersion must be numeric 1.' }
  if ("$($Pet.id)" -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$') {
    throw 'Pet id must contain 1-64 ASCII letters, numbers, dots, dashes, or underscores.'
  }
  $name = "$($Pet.name)".Trim()
  if (-not $name -or $name.Length -gt 80 -or $name -match '[\u0000-\u001f]') {
    throw 'Pet name must contain 1-80 visible characters.'
  }
  $image = "$($Pet.image)"
  if (-not $image -or $image -ne [System.IO.Path]::GetFileName($image) -or
    $image -match '[\\/:\u0000-\u001f]' -or $image -in @('.', '..') -or $image -match '[. ]$') {
    throw 'Pet image must be a safe root-level file name.'
  }
  if ([System.IO.Path]::GetExtension($image).ToLowerInvariant() -notin $script:DreamSkinPetImageExtensions) {
    throw 'Pet image format must be PNG, JPEG, or WebP.'
  }
  if ("$($Pet.position)" -notin @('bottom-left', 'bottom-right')) {
    throw 'Pet position must be bottom-left or bottom-right.'
  }
  if ("$($Pet.size)" -notin @('small', 'medium', 'large')) {
    throw 'Pet size must be small, medium, or large.'
  }
  if ("$($Pet.motion)" -notin @('none', 'float')) {
    throw 'Pet motion must be none or float.'
  }
}

function Read-DreamSkinPet {
  param(
    [Parameter(Mandatory = $true)][string]$PetDirectory,
    [switch]$SkipImageMetadata
  )
  $directory = [System.IO.Path]::GetFullPath($PetDirectory)
  Assert-DreamSkinNoReparseComponents -Path $directory
  $manifestPath = Join-Path $directory 'pet.json'
  if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Pet metadata is missing: $manifestPath" }
  try { $pet = (Read-DreamSkinUtf8File -Path $manifestPath) | ConvertFrom-Json -ErrorAction Stop }
  catch { throw "Pet metadata is invalid JSON: $manifestPath" }
  Assert-DreamSkinPetMetadata -Pet $pet
  $imagePath = Join-Path $directory "$($pet.image)"
  if (-not (Test-DreamSkinThemePathWithin -Path $imagePath -Root $directory) -or
    -not (Test-Path -LiteralPath $imagePath -PathType Leaf)) {
    throw 'Pet image must remain inside its pet directory and exist.'
  }
  Assert-DreamSkinNoReparseComponents -Path $imagePath
  if (-not $SkipImageMetadata) { Assert-DreamSkinImageFile -Path $imagePath }
  return [pscustomobject]@{
    Directory = $directory
    ManifestPath = $manifestPath
    ImagePath = $imagePath
    Pet = $pet
  }
}

function Write-DreamSkinPet {
  param(
    [Parameter(Mandatory = $true)][string]$PetDirectory,
    [Parameter(Mandatory = $true)][object]$Pet
  )
  Assert-DreamSkinPetMetadata -Pet $Pet
  Ensure-DreamSkinManagedDirectory -Path $PetDirectory -Root (Split-Path -Parent $PetDirectory)
  Write-DreamSkinUtf8FileAtomically -Path (Join-Path $PetDirectory 'pet.json') `
    -Content (($Pet | ConvertTo-Json -Depth 4) + "`r`n")
}

function Initialize-DreamSkinPetStore {
  param([string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin'))
  $paths = Get-DreamSkinPetPaths -StateRoot $StateRoot
  Ensure-DreamSkinManagedDirectory -Path $paths.Root -Root $paths.Root
  Ensure-DreamSkinManagedDirectory -Path $paths.Saved -Root $paths.Root
  Ensure-DreamSkinManagedDirectory -Path $paths.Active -Root $paths.Root
  return $paths
}

function Get-DreamSkinActivePet {
  param([string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin'))
  $paths = Initialize-DreamSkinPetStore -StateRoot $StateRoot
  if (-not (Test-Path -LiteralPath (Join-Path $paths.Active 'pet.json') -PathType Leaf)) { return $null }
  return Read-DreamSkinPet -PetDirectory $paths.Active
}

function Get-DreamSkinSavedPets {
  param(
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin'),
    [switch]$SkipImageMetadata
  )
  $paths = Initialize-DreamSkinPetStore -StateRoot $StateRoot
  $pets = @()
  foreach ($directory in Get-ChildItem -LiteralPath $paths.Saved -Directory -ErrorAction SilentlyContinue) {
    try {
      $loaded = Read-DreamSkinPet -PetDirectory $directory.FullName -SkipImageMetadata:$SkipImageMetadata
      $pets += [pscustomobject]@{ Id = "$($loaded.Pet.id)"; Name = "$($loaded.Pet.name)"; Path = $loaded.Directory }
    } catch {}
  }
  return @($pets | Sort-Object Name)
}

function Use-DreamSkinSavedPet {
  param(
    [Parameter(Mandatory = $true)][string]$PetDirectory,
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
  )
  $paths = Initialize-DreamSkinPetStore -StateRoot $StateRoot
  $directory = [System.IO.Path]::GetFullPath($PetDirectory)
  if (-not (Test-DreamSkinThemePathWithin -Path $directory -Root $paths.Saved)) {
    throw 'Saved pet must remain inside the Dream Skin pets folder.'
  }
  $saved = Read-DreamSkinPet -PetDirectory $directory
  $staging = Join-Path $paths.Root ('.active-pet-' + [guid]::NewGuid().ToString('N'))
  $backup = Join-Path $paths.Root ('.active-pet-backup-' + [guid]::NewGuid().ToString('N'))
  Ensure-DreamSkinManagedDirectory -Path $staging -Root $paths.Root
  try {
    Copy-Item -LiteralPath $saved.ImagePath -Destination (Join-Path $staging "$($saved.Pet.image)") -Force
    Write-DreamSkinPet -PetDirectory $staging -Pet $saved.Pet
    $null = Read-DreamSkinPet -PetDirectory $staging
    Move-Item -LiteralPath $paths.Active -Destination $backup -ErrorAction Stop
    try { Move-Item -LiteralPath $staging -Destination $paths.Active -ErrorAction Stop }
    catch { Move-Item -LiteralPath $backup -Destination $paths.Active -ErrorAction Stop; throw }
    Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue
    return Read-DreamSkinPet -PetDirectory $paths.Active
  } finally {
    Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue
  }
}

function Disable-DreamSkinPet {
  param([string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin'))
  $paths = Initialize-DreamSkinPetStore -StateRoot $StateRoot
  Assert-DreamSkinNoReparseComponents -Path $paths.Active
  Remove-Item -LiteralPath $paths.Active -Recurse -Force -ErrorAction Stop
  Ensure-DreamSkinManagedDirectory -Path $paths.Active -Root $paths.Root
}
