# install.ps1 — put Oriel 0.2.10 on this machine and start it.
# Run from this folder. Elevates itself if needed:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1

$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot

# ---------- elevate ----------
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Write-Host 'Elevating...' -ForegroundColor Cyan
  Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`""
  )
  exit $LASTEXITCODE
}

function Find-Oriel {
  $paths = @(
    (Join-Path $env:ProgramFiles 'Oriel\oriel.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Oriel\oriel.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Oriel\oriel.exe')
  )
  foreach ($p in $paths) { if (Test-Path $p) { return $p } }

  $shell = New-Object -ComObject WScript.Shell
  foreach ($d in @(
    (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
  )) {
    $lnk = Get-ChildItem -Path $d -Recurse -Filter '*Oriel*.lnk' -ErrorAction SilentlyContinue |
           Select-Object -First 1
    if ($lnk) {
      $target = $shell.CreateShortcut($lnk.FullName).TargetPath
      if (Test-Path $target) { return $target }
    }
  }
  return $null
}

$target = Find-Oriel

if (-not $target) {
  $setup = Join-Path $here 'Oriel_0.2.10_setup.exe'
  if (-not (Test-Path $setup)) { throw "missing $setup" }
  Write-Host 'Oriel is not installed. Installing 0.2.10...' -ForegroundColor Cyan
  Start-Process -FilePath $setup -ArgumentList '/S' -Wait
  for ($i = 0; $i -lt 90 -and -not $target; $i++) {
    Start-Sleep -Seconds 2
    $target = Find-Oriel
  }
  if (-not $target) {
    throw 'Silent install did not finish. Run Oriel_0.2.10_setup.exe by hand, then run install.ps1 again.'
  }
}

Get-Process oriel -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800

$src  = Join-Path $here 'oriel.exe'
$want = (Get-Content (Join-Path $here 'checksums.txt') |
         Where-Object { $_ -match '\soriel\.exe$' } |
         ForEach-Object { ($_ -split '\s+')[0] })

$got = (Get-FileHash $src -Algorithm SHA256).Hash.ToLower()
if ($want -and $got -ne $want) { throw "payload hash mismatch: $got" }

Copy-Item $src $target -Force
$got = (Get-FileHash $target -Algorithm SHA256).Hash.ToLower()
if ($want -and $got -ne $want) { throw "hash mismatch after copy: $got" }

Write-Host ''
Write-Host "Installed: $target" -ForegroundColor Green
Write-Host 'Starting Oriel...' -ForegroundColor Green
Start-Process $target
Write-Host ''
Write-Host 'Done. Settings -> About must read "Active on this PC".' -ForegroundColor Green
