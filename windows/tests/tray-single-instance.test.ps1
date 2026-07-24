[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$temporaryRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("codex-dream-skin-instance-$PID-" + [guid]::NewGuid().ToString('N'))
$suffix = 'test-' + [guid]::NewGuid().ToString('N')
$sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$ready = [System.Threading.EventWaitHandle]::new(
  $false, [System.Threading.EventResetMode]::ManualReset, "Local\CodexDreamSkin.$sid.Ready.$suffix"
)
$first = $null

New-Item -ItemType Directory -Path $temporaryRoot | Out-Null
try {
  $trayScript = Join-Path $root 'scripts\tray-dream-skin.ps1'
  $arguments = @(
    '-NoProfile', '-STA', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', $trayScript,
    '-StateRoot', $temporaryRoot, '-InstanceSuffix', $suffix
  )
  $first = Start-Process -FilePath powershell.exe -ArgumentList ($arguments + '-StartHidden') `
    -WindowStyle Hidden -PassThru
  if (-not $ready.WaitOne(10000)) { throw 'The hidden tray instance did not become ready.' }

  $second = Start-Process -FilePath powershell.exe -ArgumentList $arguments -WindowStyle Hidden `
    -Wait -PassThru
  if ($second.ExitCode -ne 0 -or $first.HasExited) {
    throw 'A second tray launch did not signal and retain the existing hidden instance.'
  }
  Write-Host 'PASS: second tray launch reopens the existing hidden control center.'
} finally {
  if ($null -ne $first -and -not $first.HasExited) { Stop-Process -Id $first.Id -Force }
  $ready.Dispose()
  Remove-Item -LiteralPath $temporaryRoot -Recurse -Force -ErrorAction SilentlyContinue
}
