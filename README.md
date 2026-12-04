![Neophyte. Play Warframe on your Mac.](Documentation/Media/neophyte-cover.png)

Neophyte is an unofficial macOS launcher for the Windows version of Warframe.
It opens the official Warframe Launcher, which manages game downloads,
updates, and launcher settings.

**Apple Silicon · macOS 27+ · Beta**

[Download the beta](https://github.com/Keln1/neophyte/releases/tag/v0.1.7) · [Installation](Documentation/MiniLauncher.md) · [Performance](Documentation/Performance.md)

## Install

You need an Apple Silicon Mac with macOS 27 or later, Rosetta, and a compatible
Apple Evaluation Environment for Windows Games disk image.

1. Get the Neophyte DMG from this repository's Releases and drag the app into
   Applications.
2. Open Neophyte and select the Evaluation Environment DMG obtained from
   [Apple Developer](https://developer.apple.com/games/game-porting-toolkit/).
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

## Performance

Neophyte ships a tuned Wine runtime with changes to fullscreen focus and mouse
input. On an Apple M5 we recorded three short Metal HUD samples across Metal 3
and Metal 4.

![Neophyte Metal HUD sample chart](Documentation/Media/metal-hud.png)

These are Neophyte-only spot checks. A matched comparison against CrossOver is
pending. The [performance notes](Documentation/Performance.md) include all
three observations and the comparison method.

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
