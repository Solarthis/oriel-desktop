# install.ps1 - install Oriel 0.2.10 and start it.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1            per-user, no admin needed
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Machine   all users, elevates
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Portable  same as default, no vendor installer
#
# Writes a full log to %TEMP%\oriel-install.log.
# Ends with the single line "RESULT: OK" or prints "RESULT: FAILED: <reason>" and exits 1.

[CmdletBinding()]
param([switch]$Machine, [switch]$Portable)

$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$tmpDir = if ($env:TEMP) { $env:TEMP } else { [IO.Path]::GetTempPath() }
$log  = Join-Path $tmpDir 'oriel-install.log'

function Say($msg, $colour = 'Gray') {
  Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg)
  Write-Host $msg -ForegroundColor $colour
}

function Fail($msg) {
  Say "RESULT: FAILED: $msg" 'Red'
  Write-Host ''
  Write-Host "Log: $log" -ForegroundColor Yellow
  exit 1
}

"===== install.ps1 $(Get-Date -Format s) machine=$Machine portable=$Portable" | Set-Content -LiteralPath $log
Say "source: $here"

function Test-Admin {
  (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
$isAdmin = Test-Admin
Say "admin: $isAdmin"

$pf = if ($env:ProgramFiles) { $env:ProgramFiles } else { 'C:\Program Files' }
$up = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
$la = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $up 'AppData\Local' }
$ap = if ($env:APPDATA) { $env:APPDATA } else { Join-Path $up 'AppData\Roaming' }
$userRoot = Join-Path $la 'Programs\Oriel'
$machineRoot = Join-Path $pf 'Oriel'

# ---------- where should it live ----------
$existing = $null
foreach ($p in @(
    (Join-Path $machineRoot 'oriel.exe'),
    (Join-Path $userRoot 'oriel.exe')
  )) { if (Test-Path $p) { $existing = $p; break } }

if ($existing) {
  Say "existing install: $existing"
  if ($existing -like "$pf*" -and -not $isAdmin) {
    Say 'that install needs administrator rights, relaunching elevated'
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Machine')
    if ($Portable) { $a += '-Portable' }
    & powershell.exe @a
    exit $LASTEXITCODE
  }
}

if ($Machine -and -not $isAdmin) {
  Say 'elevating for a machine-wide install'
  $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Machine')
  if ($Portable) { $a += '-Portable' }
  $p = Start-Process powershell.exe -Verb RunAs -Wait -PassThru -ArgumentList $a
  Write-Host ''
  Write-Host "Log: $log" -ForegroundColor Yellow
  exit $p.ExitCode
}

$root = if ($Machine) { $machineRoot } else { $userRoot }
$target = Join-Path $root 'oriel.exe'
$srcExe = Join-Path $here 'oriel.exe'
$srcKeys = Join-Path $here 'oriel-keys.exe'
if (-not (Test-Path $srcExe)) { Fail "missing payload $srcExe" }

# ---------- install if needed ----------
$installedByUs = $false
if (-not $existing) {
  $setup = Join-Path $here 'Oriel_0.2.10_setup.exe'
  if (-not $Portable -and (Test-Path $setup)) {
    $setupArgs = if ($Machine) { '/S /allusers' } else { '/S /currentuser' }
    Say "vendor installer $setupArgs"
    try {
      $proc = Start-Process -FilePath $setup -ArgumentList $setupArgs -PassThru
      for ($i = 0; $i -lt 45; $i++) {
        Start-Sleep -Seconds 2
        foreach ($p in @((Join-Path $machineRoot 'oriel.exe'), (Join-Path $userRoot 'oriel.exe'))) {
          if (Test-Path $p) { $existing = $p; break }
        }
        if ($existing) { break }
        if ($proc.HasExited -and $i -gt 5) { break }
      }
      if (-not $existing -and -not $proc.HasExited) { try { $proc.Kill() } catch {} }
      if ($existing) { Say "installer placed it at $existing" }
      else { Say 'installer produced nothing, using file install' 'Yellow' }
    } catch { Say "installer failed: $($_.Exception.Message)" 'Yellow' }
  } else { Say 'file install (installer skipped)' }
}

if (-not $existing) {
  Say "creating $root"
  New-Item -ItemType Directory -Path $root -Force | Out-Null
  $existing = $target
  $installedByUs = $true
}

# ---------- stop, place, verify ----------
Get-Process oriel -ErrorAction SilentlyContinue | ForEach-Object {
  Say "stopping pid $($_.Id)"; try { $_ | Stop-Process -Force } catch {}
}
Start-Sleep -Milliseconds 700

Say "copying oriel.exe -> $existing"
Copy-Item $srcExe $existing -Force
if (Test-Path $srcKeys) { Copy-Item $srcKeys (Join-Path (Split-Path $existing) 'oriel-keys.exe') -Force }

if ($installedByUs) {
  $lnk = Join-Path $ap 'Microsoft\Windows\Start Menu\Programs\Oriel.lnk'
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
if ($want -and $got -ne $want) { Fail "hash mismatch (got $got want $want)" }
Say "hash ok: $got"

Say 'starting Oriel'
Start-Process $existing
Start-Sleep -Seconds 2
$alive = @(Get-Process oriel -ErrorAction SilentlyContinue).Count -gt 0
if (-not $alive) { Say 'note: Oriel is not in the process list after 2 s' 'Yellow' }

Say 'RESULT: OK' 'Green'
Write-Host ''
Write-Host "Installed: $existing" -ForegroundColor Green
Write-Host 'Done.' -ForegroundColor Green
Write-Host "Log: $log" -ForegroundColor Yellow
