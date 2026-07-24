$ErrorActionPreference = 'Stop'

$windowsRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $windowsRoot 'installer\cedex-theme.iss'
$icon = Join-Path $windowsRoot 'installer\cedex-theme.ico'

if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) {
  throw 'The cedex-Theme Inno Setup source is missing.'
}
if (-not (Test-Path -LiteralPath $icon -PathType Leaf)) {
  throw 'The cedex-Theme multi-size application icon is missing.'
}

$source = Get-Content -LiteralPath $installer -Raw -Encoding UTF8
$requiredDirectives = @(
  '#define AppName "cedex-Theme"',
  'AppName={#AppName}',
  'OutputBaseFilename=cedex-Theme',
  'SetupIconFile=cedex-theme.ico',
  'Name: "chinesesimp"',
  '-NoShortcuts',
  'Name: "{autoprograms}\cedex-Theme"',
  'Name: "{autodesktop}\cedex-Theme"'
)
foreach ($directive in $requiredDirectives) {
  if (-not $source.Contains($directive)) {
    throw "Installer contract is missing: $directive"
  }
}

Write-Host 'PASS: cedex-Theme Chinese installer source, icon, bootstrap, and shortcuts.'
