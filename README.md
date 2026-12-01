# Caffeinate Toggle

A macOS menu bar switch for `/usr/bin/caffeinate`.

- **Left click** the cup to turn caffeinate on or off. Filled cup is on; dimmed outline is off.
- **Right click** for the menu: Keep Display Awake, Launch at Login, Quit.

The app runs `caffeinate -dims` (or `-ims` with Keep Display Awake off) tied to its own
process, so the assertion is released when the app quits. It remembers its on/off state
across restarts. It does not detect a `caffeinate` started elsewhere.

## Build

Requires macOS 13 or later and the Xcode command line tools.

```bash
./build.sh
```

This produces `build/Caffeinate Toggle.app`, ad-hoc signed. Open it to run.

Launch at login can also be managed from a shell:

```bash
"/Applications/Caffeinate Toggle.app/Contents/MacOS/CaffeinateToggle" --login-item on|off|status
```

## Licence

MIT. Copyright (c) 2026 Sovereign Edge Inc.
