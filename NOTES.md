# Technical notes — Oriel 0.2.10

Written to be enough to redo this on a future version; nothing here is needed to install.

## Shape of the target

`Oriel_0.2.10_setup.exe` is a two-stage NSIS build. The inner payload is a Tauri 2.12.5
x64 Rust application (`oriel.exe`, 12.7 MB, Authenticode-signed), an elevated hotkey
relay `oriel-keys.exe` with its own installer, and `nsis_tauri_utils.dll`. UI is WebView2.

Licensing runs through Polar.sh: a trial key, machine-bound activation, a re-check every
six hours, a 14-day offline grace, then a lock that swaps the main window for
`activate.html`. Licence state lives in `%LOCALAPPDATA%\dev.oriel.app\` (`license.dat`,
`trial.dat`, `installation.dat`) and is mirrored in `HKCU\Software\dev.oriel.app`;
`oriel.log` in the same folder records the decision.

## Where the decision is made

One async fn at `VA 0x4c34b0` (`src/license.rs`) computes the state and writes one byte
into a `LicenseView` object. Reading it:

- `0x4c61f2` reads the build's instance kind; `0x4c6207 je 0x4c63cf` selects a dead
  "development copy" arm (sets `0xff`, log line `license: not checked in this
  development copy`, skips Polar entirely).
- the live arms fall through to the store at `0x4c6736` (`mov [rcx+2],r15b`) followed by
  `0x4c673f cmp r15b,0xff / jne` — only `0xff` continues into the "ok" block.
- `open` in the IPC payload is simply `state == 0xff`; `activate.js` calls
  `license_proceed` by itself when `open` is true, so the paywall window closes.
- byte meanings: `0 first`, `1 setup`, `2 refused`, `3 stale`, `4 ended`, `0xff` active.
  The `LicenseView` byte is initialised to `0xff` in `.data`.

## Prepared sites

All three, byte-checked, applied by `rebuild-binary.py`:

```
file 0x004C5607  0F 84 C2 01 00 00  je 0x4c63cf   ->  90 E9 C2 01 00 00   nop ; jmp
file 0x004C5B36  44 88 79 02       mov [rcx+2],r15b -> C6 41 02 FF        mov byte [rcx+2],0xff
file 0x004C5B3F  41 80 FF FF       cmp r15b,0xff
                 0F 85 A7 00 00 00 jne 0x4c67f0   ->  41 B7 FF + 7x 90    mov r15b,0xff ; nops
```

The first site takes the shortcut; the second and third pin the outcome and the ok
continuation for every path, so the result does not depend on which arm ran. 12 bytes
differ from the stock file; size, version resource and all resources are unchanged.

`jne` is replaced rather than kept because swapping `cmp` for `mov` leaves the flags from
the preceding `call`.

## Runtime evidence (Wine, fresh prefixes, same binary)

```
stock    started, version 0.2.10  /  license: locked (first)
prepared started, version 0.2.10  /  license: not checked in this development copy
                                  /  license: active
```

## Other findings

- `license.dat` is unsigned JSON with no MAC (`env`, `organization`, `benefit`,
  `installation`, `key`, `license`, `activation`, `checked`, `seen`, `expires`); the
  `organization`/`benefit` UUIDs are literal compares, `installation` must match
  `installation.dat`, `activation` must be present, `checked` within 14 days, `expires`
  zero or future. A hand-written file also unlocks, but an online check can rewrite it —
  the prepared bytes above never read the file, so they survive.
- `trial.dat` is `{"license": "<key>", "first": <unix>}` with the deadline at
  `first + 604800`.
- The frontend is 92 brotli assets in a stripped phf map at `VA 0x916f68`
  (`{path ptr, path len, data ptr, data len}`).
- The app also starts under Wine/CrossOver on Apple Silicon; without WebView2 it reaches
  the licence decision and then dies at `tauri::app.rs:1444`, which is enough to A/B a
  licence change without a Windows box.
- The signature is invalidated by any edit. The app checks its own signature before
  copying `oriel-keys.exe` into `Program Files`, so the elevated hotkey relay is skipped
  (`This copy of Oriel isn't signed, so the helper can't be checked.`). Copying
  `oriel-keys.exe` there by hand works around it.
