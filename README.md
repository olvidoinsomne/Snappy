# Snappy

A native macOS window manager for snapping windows into place with keyboard shortcuts, drag-to-edge gestures, and a menu bar.

## Features

- Halves, quarters, thirds, two-thirds, sixths, maximize, center, and restore
- Customizable keyboard shortcuts (Magnet-compatible defaults)
- Drag a window to screen edges or corners to snap with a live preview
- Menu bar controls for every layout
- Optional green-button hover menu
- Multi-display support (next / previous display)
- Vertical display support
- Custom snap commands with configurable regions
- Ignore specific apps
- Configurable window gap and snap sensitivity
- Optional iCloud settings sync
- Launch at login
- Lightweight native Swift app (no dock icon)

## Default Shortcuts

| Action | Shortcut |
|---|---|
| Left Half | `⌃⌥←` |
| Right Half | `⌃⌥→` |
| Top Half | `⌃⌥↑` |
| Bottom Half | `⌃⌥↓` |
| Top Left | `⌃⌥U` |
| Top Right | `⌃⌥I` |
| Bottom Left | `⌃⌥J` |
| Bottom Right | `⌃⌥K` |
| Left Third | `⌃⌥D` |
| Center Third | `⌃⌥F` |
| Right Third | `⌃⌥G` |
| Left Two Thirds | `⌃⌥E` |
| Right Two Thirds | `⌃⌥T` |
| Maximize | `⌃⌥↩` |
| Center | `⌃⌥C` |
| Restore | `⌃⌥⌫` |
| Next Display | `⌃⌥⌘→` |
| Previous Display | `⌃⌥⌘←` |

Sixths are available from the menu bar and can be assigned shortcuts in Settings.

## Requirements

- macOS 14 or later
- Xcode 16+ (to build)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- Accessibility permission (prompted on first launch)

## Install (recommended)

Use the install script so Snappy always lives at a stable path. macOS Accessibility permission is tied to the app path/signature — launching from DerivedData after every rebuild will keep asking for access.

```bash
brew install xcodegen
./scripts/install.sh
```

This builds Release and installs to `~/Applications/Snappy.app`.

## First Launch

1. Run `./scripts/install.sh` (or open `~/Applications/Snappy.app`).
2. When macOS asks for Accessibility permission, click **Open System Settings**.
3. Enable **Snappy** under Privacy & Security → Accessibility.
4. If you see multiple Snappy entries, remove the old ones (especially anything under `DerivedData`) and keep the `~/Applications` copy.
5. Quit and reopen Snappy once after granting access.

## Build only

```bash
brew install xcodegen
xcodegen generate
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -scheme Snappy -configuration Release \
  -derivedDataPath build/DerivedData build
```

## Settings

Open **Settings…** from the Snappy menu bar icon to:

- Enable or disable shortcuts, drag snapping, and the green-button menu
- Remap any keyboard shortcut
- Create custom snap regions
- Ignore apps
- Adjust window gap and edge threshold
- Turn on launch at login and optional iCloud sync

## Notes

Snappy uses the macOS Accessibility API to move and resize windows. App Sandbox is disabled because that API requires it.
