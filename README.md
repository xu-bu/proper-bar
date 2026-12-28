# ProperBar

**A free and open-source taskbar for macOS — an alternative to [uBar](https://ubarapp.com).**

ProperBar replaces the macOS Dock with a full-width bar: a compact **Dock mode** that keeps your launcher, apps, system icons and clock on a single line, or a Windows-style **taskbar mode** with one titled tile per window. Live previews, a launcher with search and power options, quick settings and a calendar come with both. It is written from scratch in Swift (AppKit + SwiftUI), with no dependencies.

### Dock mode

![Dock mode](docs/screenshots/dock-mode.png)

### Taskbar mode

![Taskbar mode](docs/screenshots/taskbar.png)

| Launcher | Quick settings | Calendar |
|---|---|---|
| ![Launcher](docs/screenshots/launcher.png) | ![Quick settings](docs/screenshots/quick-settings.png) | ![Calendar](docs/screenshots/calendar.png) |

## Features

- **Dock mode**: icons only, edge to edge, with running indicators and badges — the macOS Dock, plus a launcher, system icons and a clock. Icon size, padding and spacing are adjustable down to the point.
- **Taskbar mode**: titled tiles, on any screen edge, four bar heights, auto-hide.
- **Window tiles**: one per window or one per app, with *Automatic* grouping that folds the busiest apps when the bar runs out of room.
- **Pinned apps** and **favorites** (files and folders, browsable as menus); reorder tiles by drag and drop, drop a file on a tile to open it with that app.
- **Live window previews** on hover, with a close button per window.
- **Launcher** with app search, folder shortcuts and lock / sleep / log out / restart / shut down. Pick its icon (Apple logo, grid, …) or use your own image.
- **Quick settings**: Wi-Fi, Bluetooth, dark mode, volume and mute, display brightness, audio output, battery and charge cycles, eject all disks.
- **Clock** with a calendar and analog clock.
- **Notification badges** mirrored from the Dock, **CPU and memory** per app while holding ⌃.
- **Multiple displays**: one bar per screen showing its own windows, mirrored bars, or a single screen. With a single display connected there is no bar: the macOS Dock is left as is.
- Optionally **hides the macOS Dock** (restored when ProperBar quits) and starts at login.

## Install

Requires macOS 15 or later on an Apple silicon Mac.

Download the `.dmg` from [Releases](https://github.com/xu-bu/proper-bar/releases), drag **ProperBar** to **Applications** and open it. The app is not notarized, so the first launch is blocked: allow it in **System Settings → Privacy & Security → Open Anyway**.

On first launch, grant **Accessibility** (needed to list and control windows) and **Screen Recording** (needed for previews only). Every release is signed by GitHub Actions with the same identity, kept only in the repo secrets, so those grants survive updates.

To build from source instead (Xcode, or just the Command Line Tools: `xcode-select --install`):

```bash
./scripts/build-app.sh
open build/ProperBar.app
```

A local build gets an ad-hoc signature, so macOS asks for the grants again after each build. To keep them, create a self-signed code-signing certificate named `ProperBar Dev` in your login keychain (Keychain Access → Certificate Assistant → Create a Certificate, type *Code Signing*): `build-app.sh` signs with it when it finds it, and after one last grant the next builds keep theirs.

## Good to know

- macOS has no API to reserve screen space, so a zoomed window can extend under the bar — same as uBar.
- Bluetooth power, display brightness, the window id lookup and screen locking rely on private APIs (the same ones used by blueutil, MonitorControl, AltTab…). They are loaded defensively: if a future macOS removes them, only the matching control disappears.
- This fork's interface is in Simplified Chinese (upstream is in French).

## Contributing

Contributions are welcome — bug reports, ideas and pull requests alike. Please open an issue to discuss bigger changes first.

```bash
./scripts/test.sh          # unit tests (tile grouping and ordering)
./scripts/build-app.sh     # build build/ProperBar.app (signed with ProperBar Dev if present, else ad-hoc)
./scripts/make-dmg.sh      # package the built app into build/ProperBar-<version>.dmg
open -n build/ProperBar.app --args --demo --demo-panel start   # sample data, handy for screenshots
```

`Sources/ProperBarCore` holds the pure tile logic and its tests; `Sources/ProperBar` is the app.

## License

[MIT](LICENSE). ProperBar is an independent project, not affiliated with uBar or its developer.
