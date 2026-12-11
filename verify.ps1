# verify.ps1 - check that the installed Oriel is the prepared binary.
#   powershell -ExecutionPolicy Bypass -File .\verify.ps1
# Prints "RESULT: OK" or "RESULT: MISMATCH". Read-only.

$ErrorActionPreference = 'Stop'

$pf = if ($env:ProgramFiles) { $env:ProgramFiles } else { 'C:\Program Files' }
$up = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
$la = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $up 'AppData\Local' }
$paths = @(
  (Join-Path $pf 'Oriel\oriel.exe'),
  (Join-Path $la 'Programs\Oriel\oriel.exe')
)
$target = $paths | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $target) { Write-Host 'RESULT: NOT INSTALLED'; exit 1 }

$want = (Get-Content (Join-Path $PSScriptRoot 'checksums.txt') |
         Where-Object { $_ -match '\soriel\.exe$' } |
         ForEach-Object { ($_ -split '\s+')[0] })
$got = (Get-FileHash $target -Algorithm SHA256).Hash.ToLower()

if ($got -ne $want) {
  Write-Host "RESULT: MISMATCH" -ForegroundColor Red
  Write-Host "  installed $target"
  Write-Host "  got       $got"
  Write-Host "  expected  $want"
  exit 2
}
Write-Host "binary ok: $target" -ForegroundColor Green

$log = Join-Path $env:LOCALAPPDATA 'dev.oriel.app\oriel.log'
if (Test-Path $log) {
  if (Select-String -Path $log -Pattern 'license: not checked in this development copy' -Quiet) {
    Write-Host 'log confirms the active state' -ForegroundColor Green
  } else {
    Write-Host 'log has no activation line yet (start Oriel once)' -ForegroundColor Yellow
  }
}
Write-Host 'RESULT: OK' -ForegroundColor Green
