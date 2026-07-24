[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'scripts\common-windows.ps1')
. (Join-Path $root 'scripts\theme-windows.ps1')
$temporaryRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("codex-dream-skin-options-$PID-" + [guid]::NewGuid().ToString('N'))

try {
  $paths = Initialize-DreamSkinThemeStore -SkillRoot $root -StateRoot $temporaryRoot
  $before = Read-DreamSkinTheme -ThemeDirectory $paths.Active
  $updated = Set-DreamSkinActiveThemeOptions -StateRoot $temporaryRoot -Appearance dark `
    -SafeArea right -TaskMode banner -FocusX 0.25 -FocusY 0.75 -Accent '#3366CC'

  if ($updated.ImagePath -cne $before.ImagePath) { throw 'Theme option editing replaced the active artwork.' }
  if ($updated.Theme.appearance -cne 'dark' -or $updated.Theme.art.safeArea -cne 'right' -or
    $updated.Theme.art.taskMode -cne 'banner' -or $updated.Theme.art.focusX -ne 0.25 -or
    $updated.Theme.art.focusY -ne 0.75 -or $updated.Theme.palette.accent -cne '#3366CC') {
    throw 'Theme option editing did not persist the requested renderer configuration.'
  }

  $invalidRejected = $false
  try { $null = Set-DreamSkinActiveThemeOptions -StateRoot $temporaryRoot -Accent 'red; background:url(bad)' } catch {
    $invalidRejected = $true
  }
  if (-not $invalidRejected) { throw 'Theme option editing accepted an unsafe accent value.' }

  $nonFiniteRejected = $false
  try { $null = Set-DreamSkinActiveThemeOptions -StateRoot $temporaryRoot -FocusX ([double]::NaN) } catch {
    $nonFiniteRejected = $true
  }
  if (-not $nonFiniteRejected) { throw 'Theme option editing accepted a non-finite focus value.' }
  Write-Host 'PASS: advanced theme appearance, layout, focus, and accent options.'
} finally {
  Remove-Item -LiteralPath $temporaryRoot -Recurse -Force -ErrorAction SilentlyContinue
}
