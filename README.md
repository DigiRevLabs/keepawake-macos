# KeepAwake — by [DigiRevLabs](https://digirevlabs.com)

> **Part of the [DigiRevLabs](https://digirevlabs.com) Open-Source Suite** — Explore more native apps, browser tools, and retro games at **[digirevlabs.com](https://digirevlabs.com)**.

A crisp, native macOS menu-bar sleep controller powered by Apple's `IOKit` power assertions (zero `caffeinate` subprocesses). Keep your Mac awake during long builds, downloads, renders, or presentations — with Smart Battery Guard protection.

## Features
- **1-Click Menu-Bar Sleep Control:** Stay awake for `15m`, `30m`, `1h`, `3h`, or `Indefinitely` with `+15m` / `+1h` quick extend
- **Built-In Smart Mouse Jiggler:** Optional cursor nudger every `15s`, `30s`, `60s`, `3m`, or `5m` in **Subtle (1px)** or **Zen Pulse** mode — with **Only When Idle** detection so it never interrupts typing or mouse clicks
- **Two Assertion Modes:** **Keep Display On** (presentations & dashboards) or **Allow Display Dim** (overnight builds & downloads while saving screen battery)
- **Smart Battery Guard:** Automatically releases the sleep assertion (and stops jiggling) if your MacBook drops to `15%`, `20%`, or `30%` on battery — or immediately when unplugged from AC
- **Native IOKit & CoreGraphics:** Uses `IOPMAssertionCreateWithName` and `CGEvent` directly — zero shell spawns, zero telemetry, sub-MB native Swift 6 binary

## Compatibility
- **macOS 13.0 Ventura or later** — Universal Binary (**Apple Silicon & Intel Macs**)

## Build & Run
```bash
git clone https://github.com/DigiRevLabs/keepawake-macos.git
cd keepawake-macos
swift test
bash scripts/bundle-app.sh 0.1.1
open dist/KeepAwake.app
```

> **Gatekeeper note for unsigned GitHub builds:** After moving `KeepAwake.app` into `/Applications`, run `xattr -cr /Applications/KeepAwake.app` once.

## License
MIT License — Copyright (c) 2026 [DigiRevLabs](https://digirevlabs.com).

