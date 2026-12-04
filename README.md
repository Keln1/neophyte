![Neophyte — play Warframe on your Mac](Documentation/Media/neophyte-cover.png)

# Neophyte

Play the Windows version of Warframe on Apple Silicon. Neophyte prepares
Wine and D3DMetal, then opens Digital Extremes' own launcher to download,
update, and play the game.

**[Download Neophyte](https://github.com/Keln1/neophyte/releases/latest)** · [Setup guide](Documentation/MiniLauncher.md) · [Performance](Documentation/Performance.md)

**Apple Silicon · macOS 27+ · Rosetta**

## Why Neophyte

- **Built for Warframe.** Install from the official download in Neophyte or
  select an MSI or EXE you already have.
- **Fullscreen and mouse input.** Wine patches handle display and focus
  restoration and use raw HID events for Warframe's mouselook.
- **Graphics controls.** Use Metal HUD to show frame timing, or switch between
  the Metal 4 and Metal 3 backends from Settings.
- **App updates.** Neophyte checks the signed GitHub update feed. You can also
  check manually from the app menu or enable automatic installation in Settings.

## Performance

| Launcher | FPS in the owner's playtest |
| :--- | ---: |
| CrossOver | ~40 |
| Neophyte | 90+ |

The numbers are approximate observations from a MacBook Pro with Apple M5.
A matched frame-time capture across both apps is still pending. The owner
also tested a fresh Warframe download on that Mac. See the [performance
notes](Documentation/Performance.md) for what was observed and how to run a
repeatable comparison.

## Get started

1. Download the [latest DMG](https://github.com/Keln1/neophyte/releases/latest)
   and drag Neophyte into Applications.
2. Click **Get Apple Runtime** and download the Evaluation Environment
   from Apple Developer in your browser. Neophyte imports it from Downloads.
   Use **Choose DMG…** for an existing file or another folder.
3. Click **Download and Install** or choose an official MSI or EXE. An
   offline EXE needs the accompanying `.bNN` files.
4. Click **Play** to open the official Warframe Launcher. Open its gear menu
   and set **Graphics API → DirectX 12** before starting the game.

The current DMG is signed ad hoc and has not been notarized. The stable
release uses standalone Warframe login. [Steam preview details](Documentation/Steam.md)

## Build and contribute

On Apple Silicon with Rosetta and the macOS 27 SDK selected:

```sh
BuildScripts/build-wine.sh tls
BuildScripts/build-mini-launcher.sh
```

[Development notes](Documentation/Development.md) · [Publishing updates](Documentation/Updates.md) · [Third-party notices](Documentation/ThirdParty.md)

Neophyte is an unofficial community project. It is not affiliated with or
endorsed by Digital Extremes, Apple, CodeWeavers, or the Wine project.
