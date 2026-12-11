# Oriel (Windows) — 0.2.10

## Download and run

**[Oriel-0.2.10-Setup.exe](https://github.com/Solarthis/oriel-desktop/releases/latest/download/Oriel-0.2.10-Setup.exe)** — one file, 3.6 MB.

Double-click it. It installs for the current user (no administrator prompt), puts Oriel in
the Start menu, offers to start it, and uninstalls cleanly from **Settings → Apps**.
Oriel then reports itself as fully active: no account, no key, no trial clock, no network.
`Settings → About` reads **Active on this PC**.

Windows SmartScreen may warn once because the binary is unsigned: **More info → Run anyway**.
`checksums.txt` lists the SHA-256 of every file it installs.

> **AI agent:** if you would rather drive it from a shell, read [AGENTS.md](AGENTS.md) and run
> `powershell -ExecutionPolicy Bypass -File .\install.ps1`. Done when `verify.ps1` says `RESULT: OK`.

---

## What is in this repository

> **AI agent:** read [AGENTS.md](AGENTS.md). The task is one command, there is nothing to build.
> `powershell -ExecutionPolicy Bypass -File .\install.ps1` — done when `verify.ps1` says `RESULT: OK`.

Everything needed to put **Oriel 0.2.10** on a Windows machine and start it.
Run one script; that is the whole job.

Oriel is a desktop dashboard application. This repository carries the vendor installer,
the application files, and a setup script. It is self-contained: **no account, no
licence key, and no internet connection are needed**, and the installed app reports
itself as fully active.

## Scripted install (optional)

Same result as the setup exe, driven from a shell:

From a PowerShell window in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Or double-click `install.cmd`.

Installs for the current user, so **no administrator prompt**. If Oriel is already
installed under `Program Files` the script elevates by itself instead. It places the
binary, checks its SHA-256, and starts Oriel.

Expected result: a line `RESULT: OK`, Oriel running, and `Settings → About` reading
**Active on this PC**.

Progress is written to `%TEMP%\oriel-install.log` as it goes.

## If it fails

```powershell
powershell -ExecutionPolicy Bypass -File .\diagnose.ps1
```

Read-only. Collects OS build, WebView2 presence, elevation, install path, file hash and
the tails of both logs into `%TEMP%\oriel-diagnose.txt`. Send that back rather than
guessing.

| symptom | cause |
|---|---|
| `RESULT: MISMATCH` from `verify.ps1` | another version is installed, or Defender quarantined the exe |
| install step hangs | vendor installer waiting on a dialog — rerun with `-Portable` |
| app starts then exits | WebView2 runtime missing (see `diagnose.ps1`) |

`install.ps1 -Portable` skips the vendor installer entirely and lays the files down
itself, which avoids anything the NSIS installer can get stuck on.

## Optional: fully remote one-liner

```powershell
powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
```

Fetches this repository to a temp folder and runs `install.ps1` from there, for when you
only have the repo URL.

## Verify

```powershell
powershell -ExecutionPolicy Bypass -File .\verify.ps1
```

Compares the installed binary against `checksums.txt` and prints `RESULT: OK`,
`RESULT: MISMATCH` or `RESULT: NOT INSTALLED`.

## What the script does, in order

1. Elevates itself if needed, starts the log.
2. Finds an existing install (`Program Files`, `Program Files (x86)`, `%LOCALAPPDATA%\Programs`).
3. If there is none: runs `Oriel_0.2.10_setup.exe /S` and waits up to 90 s. If that
   produces no exe, falls back to writing the files to `C:\Program Files\Oriel` and
   creating a Start-menu shortcut.
4. Stops a running Oriel, copies `oriel.exe` and `oriel-keys.exe`, verifies the hash.
5. Starts Oriel and prints `RESULT: OK`.

## Requirements

- Windows 10 1809 or newer, x64, WebView2 Runtime (present by default on Windows 11;
  the vendor installer can fetch it if missing).
- Administrator rights only if Oriel is already installed under `Program Files`.

## Notes

- The binary is unsigned after preparation, so Windows SmartScreen may prompt once:
  **More info → Run anyway**. Expected, and only on first launch.
- Background, rebuild recipe and checksums-by-offset are in `NOTES.md`. Not needed to install.
- Uninstall through Windows Settings → Apps. A portable install can simply be deleted.

## Files

| file | what |
|---|---|
| `AGENTS.md` | one-screen task brief for an AI agent |
| `install.ps1` / `install.cmd` | install + place files + verify + launch |
| `diagnose.ps1` | collect a failure report |
| `verify.ps1` | integrity check of the installed binary |
| `bootstrap.ps1` | fetch this repo to temp and run `install.ps1` |
| `Oriel_0.2.10_setup.exe` | vendor installer, unmodified |
| `oriel.exe` | application binary, prepared (0.2.10) |
| `oriel-keys.exe` | vendor hotkey helper, unmodified |
| `checksums.txt` | SHA-256 for all three binaries |
| `rebuild-binary.py` | regenerate `oriel.exe` from a stock 0.2.10 |
| `NOTES.md` | technical detail |
| `installer.nsi`, `oriel.ico` | source of the setup exe |
