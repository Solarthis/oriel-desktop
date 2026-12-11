# diagnose.ps1 - collect what matters for a failed Oriel install.
#   powershell -ExecutionPolicy Bypass -File .\diagnose.ps1
# Read-only. Writes %TEMP%\oriel-diagnose.txt and prints the same.

$ErrorActionPreference = 'SilentlyContinue'
$tmpDir = if ($env:TEMP) { $env:TEMP } else { [IO.Path]::GetTempPath() }
$out = Join-Path $tmpDir 'oriel-diagnose.txt'
$lines = New-Object System.Collections.Generic.List[string]

function Add($k, $v) { $lines.Add(("{0,-26} {1}" -f $k, $v)) }

Add 'time' (Get-Date -Format s)
Add 'computer' $env:COMPUTERNAME
Add 'user' "$env:USERDOMAIN\$env:USERNAME"
Add 'admin' ((New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
Add 'os' ((Get-CimInstance Win32_OperatingSystem).Caption)
Add 'build' ((Get-CimInstance Win32_OperatingSystem).BuildNumber)
Add 'arch' $env:PROCESSOR_ARCHITECTURE
Add 'powershell' $PSVersionTable.PSVersion.ToString()
Add 'executionpolicy' (Get-ExecutionPolicy)

$wv = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}' -Name pv
Add 'webview2' $(if ($wv.pv) { $wv.pv } else { 'MISSING' })

$paths = @(
  (Join-Path $env:ProgramFiles 'Oriel\oriel.exe'),
  (Join-Path $env:LOCALAPPDATA 'Programs\Oriel\oriel.exe')
)
foreach ($p in $paths) {
  if ($p -and (Test-Path $p)) {
    $h = (Get-FileHash $p -Algorithm SHA256).Hash.ToLower()
    $v = (Get-Item $p).VersionInfo.FileVersion
    Add 'install' "$p  (v$v  $h)"
  }
}
if (-not ($paths | Where-Object { $_ -and (Test-Path $_) })) { Add 'install' 'not installed' }

$state = Join-Path $env:LOCALAPPDATA 'dev.oriel.app'
Add 'state dir' $(if (Test-Path $state) { (Get-ChildItem $state | ForEach-Object { $_.Name }) -join ', ' } else { 'absent' })

$log = Join-Path $state 'oriel.log'
if (Test-Path $log) {
  $lines.Add('--- oriel.log (tail) ---')
  Get-Content $log -Tail 30 | ForEach-Object { $lines.Add($_) }
}
$ilog = Join-Path $tmpDir 'oriel-install.log'
if (Test-Path $ilog) {
  $lines.Add('--- oriel-install.log (tail) ---')
  Get-Content $ilog -Tail 40 | ForEach-Object { $lines.Add($_) }
}

$lines | Set-Content -LiteralPath $out
$lines | ForEach-Object { Write-Host $_ }
Write-Host ''
Write-Host "saved: $out" -ForegroundColor Yellow
