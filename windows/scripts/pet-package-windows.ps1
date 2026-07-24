Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$script:DreamSkinPetPackageMaxBytes = 18 * 1024 * 1024
$script:DreamSkinPetManifestMaxBytes = 32 * 1024

function Assert-DreamSkinPetPackageFileName {
  param([Parameter(Mandatory = $true)][string]$Name)
  if (-not $Name -or $Name.Length -gt 120 -or $Name.IndexOfAny([System.IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
    $Name -match '[\\/:\u0000-\u001f]' -or $Name -in @('.', '..') -or $Name -match '[. ]$') {
    throw "Pet package entry must be a safe root-level file name: $Name"
  }
  $baseName = [System.IO.Path]::GetFileNameWithoutExtension($Name)
  if ($baseName -match '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') {
    throw "Pet package entry uses a reserved Windows file name: $Name"
  }
}

function Read-DreamSkinBoundedPetEntry {
  param(
    [Parameter(Mandatory = $true)][System.IO.Compression.ZipArchiveEntry]$Entry,
    [Parameter(Mandatory = $true)][long]$MaximumBytes
  )
  if ($Entry.Length -lt 1 -or $Entry.Length -gt $MaximumBytes) {
    throw "Pet package entry exceeds its size limit: $($Entry.FullName)"
  }
  $source = $Entry.Open()
  $memory = [System.IO.MemoryStream]::new()
  try {
    $buffer = New-Object byte[] 81920
    while (($count = $source.Read($buffer, 0, $buffer.Length)) -gt 0) {
      if ($memory.Length + $count -gt $MaximumBytes) {
        throw "Pet package entry expanded beyond its size limit: $($Entry.FullName)"
      }
      $memory.Write($buffer, 0, $count)
    }
    return $memory.ToArray()
  } finally { $source.Dispose(); $memory.Dispose() }
}

function Get-DreamSkinPetPackageContent {
  param([Parameter(Mandatory = $true)][string]$PackagePath)
  $fullPath = [System.IO.Path]::GetFullPath($PackagePath)
  if ([System.IO.Path]::GetExtension($fullPath).ToLowerInvariant() -cne '.codexpet') {
    throw 'Pet package file must use the .codexpet extension.'
  }
  if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { throw "Pet package does not exist: $fullPath" }
  $length = (Get-Item -LiteralPath $fullPath -Force).Length
  if ($length -lt 1 -or $length -gt $script:DreamSkinPetPackageMaxBytes) {
    throw 'Pet package must be between 1 byte and 18 MB.'
  }
  $archive = [System.IO.Compression.ZipFile]::OpenRead($fullPath)
  try {
    if ($archive.Entries.Count -ne 2) { throw 'Pet package must contain exactly pet.json and one image.' }
    $names = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $archive.Entries) {
      Assert-DreamSkinPetPackageFileName -Name $entry.FullName
      if (-not $names.Add($entry.FullName)) { throw "Duplicate pet package entry: $($entry.FullName)" }
    }
    $manifestEntry = @($archive.Entries | Where-Object { $_.FullName -ceq 'pet.json' })
    if ($manifestEntry.Count -ne 1) { throw 'Pet package is missing the root pet.json manifest.' }
    $manifestBytes = Read-DreamSkinBoundedPetEntry -Entry $manifestEntry[0] `
      -MaximumBytes $script:DreamSkinPetManifestMaxBytes
    try {
      $utf8 = [System.Text.UTF8Encoding]::new($false, $true)
      $pet = $utf8.GetString($manifestBytes) | ConvertFrom-Json -ErrorAction Stop
    } catch { throw 'Pet package manifest is not valid UTF-8 JSON.' }
    Assert-DreamSkinPetMetadata -Pet $pet
    $imageEntry = @($archive.Entries | Where-Object { $_.FullName -ceq "$($pet.image)" })
    if ($imageEntry.Count -ne 1) { throw 'Pet package image does not match pet.json.' }
    $imageBytes = Read-DreamSkinBoundedPetEntry -Entry $imageEntry[0] -MaximumBytes $script:DreamSkinMaxImageBytes
    return [pscustomobject]@{ Pet = $pet; ImageBytes = $imageBytes }
  } finally { $archive.Dispose() }
}

function Import-DreamSkinPetPackage {
  param(
    [Parameter(Mandatory = $true)][string]$PackagePath,
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
  )
  $content = Get-DreamSkinPetPackageContent -PackagePath $PackagePath
  $paths = Initialize-DreamSkinPetStore -StateRoot $StateRoot
  $destination = Join-Path $paths.Saved "$($content.Pet.id)"
  Assert-DreamSkinNoReparseComponents -Path $destination
  if (Test-Path -LiteralPath $destination) { throw "Pet is already installed: $($content.Pet.name)" }
  $staging = Join-Path $paths.Saved ('.import-' + [guid]::NewGuid().ToString('N'))
  Ensure-DreamSkinManagedDirectory -Path $staging -Root $paths.Root
  try {
    $imagePath = Join-Path $staging "$($content.Pet.image)"
    [System.IO.File]::WriteAllBytes($imagePath, $content.ImageBytes)
    Assert-DreamSkinImageFile -Path $imagePath
    Write-DreamSkinPet -PetDirectory $staging -Pet $content.Pet
    $null = Read-DreamSkinPet -PetDirectory $staging
    Move-Item -LiteralPath $staging -Destination $destination -ErrorAction Stop
    return Read-DreamSkinPet -PetDirectory $destination
  } finally { Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue }
}
