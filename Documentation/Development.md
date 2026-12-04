# Warframe on Apple Silicon

Development workspace for running Digital Extremes' official Windows client in
a standalone macOS app. The current milestone is Wine and Direct3D 12
validation. See [the status and source review](Runtime.md).

## Build and test the Wine baseline

On Apple Silicon with Rosetta and the macOS 27 SDK selected, run:

```sh
BuildScripts/build-wine.sh
Tests/test-wine.sh
xcrun swift Tests/metal-capabilities.swift
```

The build pins and checks source and toolchain archives. It places its logs,
object files and development runtime under `.build/wine`. The Win32 smoke tests
use a disposable Wine prefix for each run.

For the variant with Schannel backed by GnuTLS and the official CDN HTTPS
check, run:

```sh
BuildScripts/build-wine.sh tls
Tests/test-wine.sh https
```

This variant is built from open source into `.build/wine/runtime-tls`.

## Import Apple's graphics components

The Apple Developer downloads page requires an authenticated Apple session.
Obtain the Game Porting Toolkit or Evaluation Environment DMG from
[Apple](https://developer.apple.com/games/game-porting-toolkit/) and review the
license inside the image. For a licensed local test, pass that image to
`BuildScripts/import-d3dmetal.sh`. The script mounts it read-only and stages the
unmodified redistributable runtime and accompanying notices under
`.build/d3dmetal`. It validates Apple's signatures on the two native components
and records the image hash and D3DMetal bundle version. The import needs a
compatible image and a successful DX12 test before it can form part of a game
runtime. Run `Tests/test-wine.sh d3d12` to test rendering, a queue fence and pixel readback
in a disposable runtime copy. The test checks the actual D3DMetal framework
load. A separate GPU trace and a real game launch are required to establish
presentation and compatibility.

## Local Warframe evaluation

With the TLS Wine variant built and D3DMetal imported, the official Windows
MSI can be run in the workspace-owned evaluation prefix:

```sh
BuildScripts/evaluate-warframe.sh install /path/to/official-Warframe.msi
```

Pass the existing Warframe game directory as a third argument to clone its
`Cache.Windows` on APFS. The official launcher validates the independent clone
and pulls the required files from its CDN.

This prepares the standalone launcher. Read and accept the Warframe license
in its window to allow the vendor updater to continue. The evaluation uses
an independent prefix and runtime beneath `.build/warframe-evaluation`.
`launch` reopens the official updater after it has closed. Once it finishes,
`play` launches the updated Windows client with Direct3D 12 and its ordinary
login flow. Use `stop` to stop Wine processes for this prefix. The launcher can start a full download,
so allocate the storage listed on
[Warframe's download page](https://www.warframe.com/en/download).

### Open the official launcher from Finder

Run `BuildScripts/evaluate-warframe.sh prepare-launcher` once for the evaluation
prefix to install the hash-checked Wine Gecko package. Then run
`BuildScripts/build-launcher-app.sh` to build
`.build/apps/Warframe Launcher.app`. The shortcut opens the vendor's classic
launcher, including its gear menu, with `-nocef`. It targets the workspace's
existing evaluation installation. Move the shortcut freely while keeping the
workspace at its build-time path. Close the game before opening the updater.

### Neophyte disk image

`BuildScripts/build-mini-launcher.sh --local` builds the portable test disk
image under `.build/mini-launcher` and installs the macOS app under
`~/Applications`, using the existing evaluation setup on this Mac.
See [Neophyte setup](MiniLauncher.md) for a clean install.
