Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$script:DreamSkinThemePackageExtension = '.codexskin'
$script:DreamSkinThemeManifestMaxBytes = 64 * 1024
$script:DreamSkinThemePackageMaxBytes = 18 * 1024 * 1024

function Assert-DreamSkinThemePackageFileName {
  param([Parameter(Mandatory = $true)][string]$Name)
  if (-not $Name -or $Name.Length -gt 120 -or $Name.IndexOfAny([System.IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
    $Name -match '[\\/:\u0000-\u001f]' -or
    $Name -in @('.', '..') -or $Name -match '[. ]$') {
    throw "Theme package entry must be a safe root-level file name: $Name"
  }
  $baseName = [System.IO.Path]::GetFileNameWithoutExtension($Name)
  if ($baseName -match '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') {
    throw "Theme package entry uses a reserved Windows file name: $Name"
  }
}

function Assert-DreamSkinThemePackageMetadata {
  param([Parameter(Mandatory = $true)][object]$Theme)
  if ($null -eq $Theme -or $Theme -is [string] -or $Theme -is [array]) {
    throw 'Theme package metadata must be a JSON object.'
  }
  $allowed = @(
    'schemaVersion', 'id', 'name', 'brandSubtitle', 'tagline', 'projectPrefix',
    'projectLabel', 'statusText', 'quote', 'image', 'appearance', 'art', 'palette',
    'typography', 'effects'
  )
  foreach ($property in $Theme.PSObject.Properties) {
    if ($property.Name -notin $allowed) { throw "Unsupported theme package field: $($property.Name)" }
  }
  if ($Theme.schemaVersion -isnot [System.ValueType] -or $Theme.schemaVersion -is [bool] -or
    $Theme.schemaVersion -ne 1) { throw 'Theme package schemaVersion must be numeric 1.' }
  $id = "$($Theme.id)"
  if ($id -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$') {
    throw 'Theme package id must contain 1-64 ASCII letters, numbers, dots, dashes, or underscores.'
  }
  $name = "$($Theme.name)".Trim()
  if (-not $name -or $name.Length -gt 80 -or $name -match '[\u0000-\u001f]') {
    throw 'Theme package name must contain 1-80 visible characters.'
  }
  Assert-DreamSkinThemePackageFileName -Name "$($Theme.image)"
  if ([System.IO.Path]::GetExtension("$($Theme.image)").ToLowerInvariant() -notin
    @('.png', '.jpg', '.jpeg', '.webp')) {
    throw 'Theme package image format is not supported.'
  }
  if ("$($Theme.appearance)" -notin @('auto', 'light', 'dark')) {
    throw 'Theme package appearance is invalid.'
  }
  if ($Theme.art -isnot [pscustomobject] -or "$($Theme.art.safeArea)" -notin @('auto', 'left', 'right', 'center', 'none') -or
    "$($Theme.art.taskMode)" -notin @('auto', 'ambient', 'banner', 'off')) {
    throw 'Theme package art layout is invalid.'
  }
  foreach ($focusName in @('focusX', 'focusY')) {
    $value = $Theme.art.$focusName
    if ($null -ne $value -and ($value -isnot [System.ValueType] -or $value -is [bool] -or
        [double]::IsNaN([double]$value) -or
        [double]::IsInfinity([double]$value) -or $value -lt 0 -or $value -gt 1)) {
      throw "Theme package $focusName must be between 0 and 1, or empty."
    }
  }
  if ($null -ne $Theme.palette -and $Theme.palette -isnot [pscustomobject]) {
    throw 'Theme package palette must be an object.'
  }
  if ($null -ne $Theme.palette -and $Theme.palette.accent -and
    "$($Theme.palette.accent)" -notmatch '^#[0-9a-fA-F]{6}$') {
    throw 'Theme package accent must use #RRGGBB notation.'
  }
  if ($null -ne $Theme.typography) {
    if ($Theme.typography -isnot [pscustomobject]) {
      throw 'Theme package typography must be an object.'
    }
    foreach ($property in $Theme.typography.PSObject.Properties) {
      if ($property.Name -notin @('preset', 'tracking')) {
        throw "Unsupported theme typography field: $($property.Name)"
      }
    }
    if ("$($Theme.typography.preset)" -notin @('system', 'editorial', 'cinematic', 'technical') -or
      "$($Theme.typography.tracking)" -notin @('normal', 'relaxed', 'wide')) {
      throw 'Theme package typography is invalid.'
    }
  }
  if ($null -ne $Theme.effects) {
    if ($Theme.effects -isnot [pscustomobject]) {
      throw 'Theme package effects must be an object.'
    }
    foreach ($property in $Theme.effects.PSObject.Properties) {
      if ($property.Name -notin @('surface', 'glow')) {
        throw "Unsupported theme effects field: $($property.Name)"
      }
    }
    if ("$($Theme.effects.surface)" -notin @('default', 'glass', 'crystal') -or
      "$($Theme.effects.glow)" -notin @('none', 'soft', 'accent')) {
      throw 'Theme package effects are invalid.'
    }
  }
  foreach ($textField in @('brandSubtitle', 'tagline', 'projectPrefix', 'projectLabel', 'statusText', 'quote')) {
    if ($null -ne $Theme.$textField -and
      ($Theme.$textField -isnot [string] -or $Theme.$textField.Length -gt 200 -or
        $Theme.$textField -match '[\u0000-\u0008\u000b\u000c\u000e-\u001f]')) {
      throw "Theme package text field is invalid: $textField"
    }
  }
}

function Read-DreamSkinBoundedZipEntry {
  param(
    [Parameter(Mandatory = $true)][System.IO.Compression.ZipArchiveEntry]$Entry,
    [Parameter(Mandatory = $true)][long]$MaximumBytes
  )
  if ($Entry.Length -lt 1 -or $Entry.Length -gt $MaximumBytes) {
    throw "Theme package entry exceeds its size limit: $($Entry.FullName)"
  }
  $source = $Entry.Open()
  $memory = [System.IO.MemoryStream]::new()
  try {
    $buffer = New-Object byte[] 81920
    while (($count = $source.Read($buffer, 0, $buffer.Length)) -gt 0) {
      if ($memory.Length + $count -gt $MaximumBytes) {
        throw "Theme package entry expanded beyond its size limit: $($Entry.FullName)"
      }
      $memory.Write($buffer, 0, $count)
    }
    return $memory.ToArray()
  } finally { $source.Dispose(); $memory.Dispose() }
}

function Get-DreamSkinThemePackageContent {
  param([Parameter(Mandatory = $true)][string]$PackagePath)
  $fullPath = [System.IO.Path]::GetFullPath($PackagePath)
  if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { throw "Theme package does not exist: $fullPath" }
  $length = (Get-Item -LiteralPath $fullPath -Force).Length
  if ($length -lt 1 -or $length -gt $script:DreamSkinThemePackageMaxBytes) {
    throw 'Theme package must be between 1 byte and 18 MB.'
  }
  $archive = [System.IO.Compression.ZipFile]::OpenRead($fullPath)
  try {
    if ($archive.Entries.Count -ne 2) { throw 'Theme package must contain exactly theme.json and one image.' }
    $names = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $archive.Entries) {
      Assert-DreamSkinThemePackageFileName -Name $entry.FullName
      if (-not $names.Add($entry.FullName)) { throw "Duplicate theme package entry: $($entry.FullName)" }
    }
    $manifestEntry = @($archive.Entries | Where-Object { $_.FullName -ceq 'theme.json' })
    if ($manifestEntry.Count -ne 1) { throw 'Theme package is missing the root theme.json manifest.' }
    $manifestBytes = Read-DreamSkinBoundedZipEntry -Entry $manifestEntry[0] `
      -MaximumBytes $script:DreamSkinThemeManifestMaxBytes
    try {
      $utf8 = [System.Text.UTF8Encoding]::new($false, $true)
      $theme = $utf8.GetString($manifestBytes) | ConvertFrom-Json -ErrorAction Stop
    } catch { throw 'Theme package manifest is not valid UTF-8 JSON.' }
    Assert-DreamSkinThemePackageMetadata -Theme $theme
    $imageEntry = @($archive.Entries | Where-Object { $_.FullName -ceq "$($theme.image)" })
    if ($imageEntry.Count -ne 1) { throw 'Theme package image does not match theme.json.' }
    $imageBytes = Read-DreamSkinBoundedZipEntry -Entry $imageEntry[0] -MaximumBytes $script:DreamSkinMaxImageBytes
    return [pscustomobject]@{ Theme = $theme; ManifestBytes = $manifestBytes; ImageBytes = $imageBytes }
  } finally { $archive.Dispose() }
}

function Import-DreamSkinThemePackage {
  param(
    [Parameter(Mandatory = $true)][string]$PackagePath,
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
  )
  $content = Get-DreamSkinThemePackageContent -PackagePath $PackagePath
  $paths = Get-DreamSkinThemePaths -StateRoot $StateRoot
  Ensure-DreamSkinManagedDirectory -Path $paths.Root -Root $paths.Root
  Ensure-DreamSkinManagedDirectory -Path $paths.Saved -Root $paths.Root
  $destination = Join-Path $paths.Saved "$($content.Theme.id)"
  Assert-DreamSkinNoReparseComponents -Path $destination
  if (Test-Path -LiteralPath $destination) { throw "Theme is already installed: $($content.Theme.name)" }
  $staging = Join-Path $paths.Saved ('.import-' + [guid]::NewGuid().ToString('N'))
  Ensure-DreamSkinManagedDirectory -Path $staging -Root $paths.Root
  try {
    $imagePath = Join-Path $staging "$($content.Theme.image)"
    Assert-DreamSkinNoReparseComponents -Path $imagePath
    [System.IO.File]::WriteAllBytes($imagePath, $content.ImageBytes)
    Assert-DreamSkinImageFile -Path $imagePath
    Write-DreamSkinTheme -ThemeDirectory $staging -Theme $content.Theme
    $null = Read-DreamSkinTheme -ThemeDirectory $staging
    Move-Item -LiteralPath $staging -Destination $destination -ErrorAction Stop
    return Read-DreamSkinTheme -ThemeDirectory $destination
  } finally {
    if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue }
  }
}

function Export-DreamSkinThemePackage {
  param(
    [Parameter(Mandatory = $true)][string]$ThemeDirectory,
    [Parameter(Mandatory = $true)][string]$PackagePath,
    [string]$StateRoot = (Join-Path $env:LOCALAPPDATA 'CodexDreamSkin')
  )
  $paths = Get-DreamSkinThemePaths -StateRoot $StateRoot
  $directory = [System.IO.Path]::GetFullPath($ThemeDirectory)
  if (-not (Test-DreamSkinThemePathWithin -Path $directory -Root $paths.Saved)) {
    throw 'Only a saved local theme can be exported.'
  }
  $theme = Read-DreamSkinTheme -ThemeDirectory $directory
  Assert-DreamSkinThemePackageMetadata -Theme $theme.Theme
  $target = [System.IO.Path]::GetFullPath($PackagePath)
  if ([System.IO.Path]::GetExtension($target).ToLowerInvariant() -cne $script:DreamSkinThemePackageExtension) {
    throw 'Theme package file must use the .codexskin extension.'
  }
  $parent = [System.IO.Path]::GetDirectoryName($target)
  if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw "Theme package folder does not exist: $parent" }
  $temporary = Join-Path $parent ('.dream-package-' + [guid]::NewGuid().ToString('N') + '.tmp')
  try {
    $archive = [System.IO.Compression.ZipFile]::Open($temporary, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
      [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $theme.ThemePath, 'theme.json')
      [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $theme.ImagePath, "$($theme.Theme.image)")
    } finally { $archive.Dispose() }
    $null = Get-DreamSkinThemePackageContent -PackagePath $temporary
    if (Test-Path -LiteralPath $target -PathType Leaf) {
      [System.IO.File]::Replace($temporary, $target, $null)
    } else { Move-Item -LiteralPath $temporary -Destination $target -ErrorAction Stop }
    return $target
  } finally { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
}
