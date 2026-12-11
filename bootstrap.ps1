# bootstrap.ps1 — fetch this repository to a temp folder and run install.ps1.
#   powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
# Optional first argument: a branch or tag (default: main).

param([string]$Ref = 'main')

$ErrorActionPreference = 'Stop'
$repo = 'Solarthis/oriel-desktop'
$tmp  = Join-Path $env:TEMP ("oriel-install-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

try {
  $zip = Join-Path $tmp 'src.zip'
  Write-Host "Fetching $repo@$Ref ..." -ForegroundColor Cyan
  Invoke-WebRequest -Uri "https://codeload.github.com/$repo/zip/refs/heads/$Ref" -OutFile $zip -UseBasicParsing
  Expand-Archive -Path $zip -DestinationPath $tmp -Force

  $dir = Get-ChildItem -Path $tmp -Directory | Select-Object -First 1
  if (-not $dir) { throw 'archive did not unpack' }

  & (Join-Path $dir.FullName 'install.ps1')
}
finally {
  Start-Sleep -Seconds 1
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
