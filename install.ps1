# install.ps1 - install Oriel 0.2.10 and start it.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Portable   (skip the vendor installer)
#
# Elevates itself. Writes a full log to %TEMP%\oriel-install.log.
# Ends with a single line "RESULT: OK" or throws with the reason.

[CmdletBinding()]
param([switch]$Portable)

$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$log  = Join-Path $env:TEMP 'oriel-install.log'

function Say($msg, $colour = 'Gray') {
  $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg
  Add-Content -LiteralPath $log -Value $line
  Write-Host $msg -ForegroundColor $colour
}

"===== install.ps1 $(Get-Date -Format s) =====" | Set-Content -LiteralPath $log
Say "source: $here"
Say "portable: $Portable"

# ---------- elevate ----------
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($id)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Say 'not elevated, relaunching as administrator'
  $argsList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
  if ($Portable) { $argsList += '-Portable' }
  $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru -ArgumentList $argsList
  Say "elevated child exited $($p.ExitCode)"
  if ($p.ExitCode -ne 0) { exit $p.ExitCode }
  Write-Host ''
  Write-Host "Log: $log" -ForegroundColor Yellow
  exit 0
}

$root = Join-Path $env:ProgramFiles 'Oriel'
$target = Join-Path $root 'oriel.exe'
$keys = Join-Path $root 'oriel-keys.exe'
$srcExe  = Join-Path $here 'oriel.exe'
$srcKeys = Join-Path $here 'oriel-keys.exe'

if (-not (Test-Path $srcExe)) { throw "missing payload: $srcExe" }

# ---------- already installed elsewhere? ----------
$existing = $null
foreach ($p in @(
    (Join-Path $env:ProgramFiles 'Oriel\oriel.exe'),
    ($(if (${env:ProgramFiles(x86)}) { Join-Path ${env:ProgramFiles(x86)} 'Oriel\oriel.exe' })),
    (Join-Path $env:LOCALAPPDATA 'Programs\Oriel\oriel.exe')
  )) {
  if ($p -and (Test-Path $p)) { $existing = $p; break }
}
if ($existing) { Say "found existing install: $existing" }
else { Say 'no existing install' }

# ---------- install if needed ----------
$installedByUs = $false
if (-not $existing) {
  if (-not $Portable) {
    $setup = Join-Path $here 'Oriel_0.2.10_setup.exe'
    if (Test-Path $setup) {
      Say 'starting vendor installer silently (/S)'
      $proc = Start-Process -FilePath $setup -ArgumentList '/S' -PassThru
      for ($i = 0; $i -lt 45; $i++) {
        Start-Sleep -Seconds 2
        if (Test-Path (Join-Path $env:ProgramFiles 'Oriel\oriel.exe')) { break }
        if (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\Oriel\oriel.exe')) { break }
        if ($proc.HasExited -and $i -gt 5) { break }
      }
      foreach ($p in @(
          (Join-Path $env:ProgramFiles 'Oriel\oriel.exe'),
          (Join-Path $env:LOCALAPPDATA 'Programs\Oriel\oriel.exe'))) {
        if (Test-Path $p) { $existing = $p; break }
      }
      if ($existing) { Say "installer put it at $existing" }
      else {
        Say 'silent install did not produce an exe, falling back to portable install' 'Yellow'
        if (-not $proc.HasExited) { try { $proc.Kill() } catch {} }
      }
    } else { Say 'vendor installer missing, portable install' 'Yellow' }
  }
}

if (-not $existing) {
  Say "creating $root"
  New-Item -ItemType Directory -Path $root -Force | Out-Null
  $existing = $target
  $installedByUs = $true
}

# ---------- stop, place, verify ----------
Get-Process oriel -ErrorAction SilentlyContinue | ForEach-Object {
  Say "stopping pid $($_.Id)"
  try { $_ | Stop-Process -Force } catch {}
}
Start-Sleep -Milliseconds 800

Say "copying oriel.exe -> $existing"
Copy-Item $srcExe $existing -Force

if (Test-Path $srcKeys) {
  # helper sits next to the app; only meaningful when the app installs from Program Files
  $keysTarget = Join-Path (Split-Path $existing) 'oriel-keys.exe'
  Copy-Item $srcKeys $keysTarget -Force
  Say "copied helper -> $keysTarget"
}

if ($installedByUs) {
  $lnk = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Oriel.lnk'
  try {
    $sh = New-Object -ComObject WScript.Shell
    $s = $sh.CreateShortcut($lnk)
    $s.TargetPath = $existing
    $s.WorkingDirectory = Split-Path $existing
    $s.IconLocation = $existing
    $s.Save()
    Say "shortcut: $lnk"
  } catch { Say "shortcut failed: $($_.Exception.Message)" 'Yellow' }
}

$want = (Get-Content (Join-Path $here 'checksums.txt') |
         Where-Object { $_ -match '\soriel\.exe$' } |
         ForEach-Object { ($_ -split '\s+')[0] })
$got = (Get-FileHash $existing -Algorithm SHA256).Hash.ToLower()
if ($want -and $got -ne $want) { throw "hash mismatch: got $got want $want" }
Say "hash ok: $got"

Say 'starting Oriel'
Start-Process $existing

Say 'RESULT: OK' 'Green'
Write-Host ''
Write-Host "Installed and running: $existing" -ForegroundColor Green
Write-Host 'Settings -> About must read "Active on this PC".' -ForegroundColor Green
Write-Host "Log: $log" -ForegroundColor Yellow
