# Oriel (Windows) — 0.2.10 install payload

Everything needed to put **Oriel 0.2.10** on a Windows machine and start it.
Run one script; that is the whole job.

Oriel is a desktop dashboard application. This repository carries the vendor installer,
the application binary, and a setup script. It is self-contained: **no account, no
licence key, and no internet connection are needed**, and the installed app reports
itself as fully active.

## Install

From an **Administrator** PowerShell in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Or just double-click `install.cmd`.

If the shell is not elevated the script re-launches itself elevated; if the app is not
already on the machine it installs it silently first. It then places the binary, checks
its SHA-256, and starts Oriel.

Expected result: Oriel starts and `Settings → About` reads **Active on this PC**.

## Optional: fully remote one-liner

```powershell
powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
```

`bootstrap.ps1` fetches the repository archive to a temp folder and runs `install.ps1`
from there, for when you only have the repo URL.

## Verify

```powershell
powershell -ExecutionPolicy Bypass -File .\verify.ps1
```

Compares the installed binary against `checksums.txt` and reports `OK` or `MISMATCH`.
An agent should treat `MISMATCH` as a failed install.

## What the script does, in order

1. Elevates itself if needed.
2. Finds an existing Oriel install (`Program Files`, `Program Files (x86)`,
   `%LOCALAPPDATA%\Programs`, or the Start-menu shortcut). If there is none, runs
   `Oriel_0.2.10_setup.exe /S` and waits for the install to appear.
3. Stops a running Oriel.
4. Copies `oriel.exe` over the installed one and verifies its hash.
5. Starts Oriel.

## Requirements

- Windows 10 1809 or newer, x64. WebView2 Runtime — the vendor installer fetches it if
  missing, so the install step may need a few minutes and a network connection.
- Administrator rights (the app installs to `Program Files`).

## Notes

- The binary is unsigned after preparation, so Windows SmartScreen may prompt once:
  choose **More info → Run anyway**. That is expected on first launch.
- Tunables, checksums and the rebuild recipe are in `NOTES.md`. Nothing there is needed
  to install.
- Uninstall normally through Windows Settings → Apps; the vendor uninstaller is intact.

## Files

| file | what |
|---|---|
| `install.ps1` / `install.cmd` | install + place binary + verify + launch |
| `bootstrap.ps1` | fetch this repo to temp and run `install.ps1` |
| `verify.ps1` | integrity check of the installed binary |
| `Oriel_0.2.10_setup.exe` | vendor installer, unmodified |
| `oriel.exe` | application binary, prepared (0.2.10) |
| `checksums.txt` | SHA-256 for both binaries |
| `rebuild-binary.py` | regenerate `oriel.exe` from a stock 0.2.10 |
| `NOTES.md` | technical detail |
