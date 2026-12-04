![Neophyte. Play Warframe on your Mac.](Documentation/Media/neophyte-cover.png)

Neophyte is an unofficial macOS launcher for the Windows version of Warframe.
It opens the official Warframe Launcher, which manages game downloads,
updates, and launcher settings.

**Apple Silicon · macOS 27+ · Beta**

[Download the beta](https://github.com/Keln1/neophyte/releases/tag/v0.1.9) · [Installation](Documentation/MiniLauncher.md) · [Performance](Documentation/Performance.md)

## Install

You need an Apple Silicon Mac with macOS 27 or later, Rosetta, and a compatible
Apple Evaluation Environment for Windows Games disk image.

1. Get the Neophyte DMG from this repository's Releases and drag the app into
   Applications.
2. Open Neophyte and click **Get Apple Runtime**. Download the Evaluation
   Environment in your browser from Apple Developer. Neophyte imports it when
   it arrives in Downloads. If the file is already on your Mac or saved
   elsewhere, use **Choose DMG…**.
3. Click **Download and Install**, or select an official Warframe MSI or EXE.
   An offline EXE needs its accompanying `.bNN` files in the same folder.
4. Click **Play** to open the official launcher and let it update the game.

The beta DMG is ad-hoc signed and has not been notarized. macOS may block it on
another Mac. See the [installation guide](Documentation/MiniLauncher.md) for
requirements and the [beta notes](Documentation/Release-0.1.7.md) for coverage.

## Settings

Metal HUD shows FPS and frame time. Metal 4 is the default graphics mode.
Metal 3 is available for compatibility testing. Changes take effect the next
time you open the official launcher. **Files and Logs** opens Neophyte's data
folder.

## Steam login preview

The optional **Play with Steam** mode is a local development preview. It
requires a separately prepared bridge. The public DMG supports standalone
Warframe login and omits the Steam bridge binaries. See the
[Steam preview notes](Documentation/Steam.md) for what has been tested.

## Performance

In the project owner's Warframe playtest on a **MacBook Pro with Apple M5**,
CrossOver ran at around **40 FPS** and Neophyte reached **90+ FPS**. These are approximate observations from one
playtest. There is no matched frame-time capture, so the numbers may vary
with the scene, hardware, and settings.

- **Fullscreen:** Neophyte includes fixes for restoring focus and display
  state after switching apps. The project owner reported stable play in the
  latest test.
- **Mouse input:** The runtime uses a dedicated mouselook path that reads
  raw HID mouse input. Input latency has not been measured head-to-head.

See the [performance notes](Documentation/Performance.md) for what was
observed and how a repeatable comparison would be run.

## Build from source

On Apple Silicon with Rosetta and the macOS 27 SDK selected:

```sh
BuildScripts/build-wine.sh tls
BuildScripts/build-mini-launcher.sh
```

The DMG is written to `.build/mini-launcher/Neophyte.dmg`. See the
[development notes](Documentation/Development.md) for lower-level setup and
smoke tests, and [third-party notices](Documentation/ThirdParty.md) for source
and license information.

Neophyte is an independent community project. It is not affiliated with or
endorsed by Digital Extremes, Apple, CodeWeavers, or the Wine project.
