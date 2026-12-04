# Neophyte 0.1.9 Beta

This release adds source-level support for an optional local Steam bridge.
With a compatible bridge present, **Play with Steam** opens the official
Warframe Launcher in Steam mode. The public DMG omits the bridge binaries
and uses the standard standalone Warframe login.

The local bridge was tested in a disposable Wine prefix for loading the Mac
Steam library and passing launch arguments. Warframe account authentication
has not been verified.

The public installer still supports automatic import of an Apple runtime DMG
downloaded from Apple Developer. Requires Apple Silicon, macOS 27 or later,
and Rosetta. The DMG is ad-hoc signed and has not been notarized.

[Setup guide](https://github.com/Keln1/neophyte/blob/v0.1.9/Documentation/MiniLauncher.md) · [Steam preview notes](https://github.com/Keln1/neophyte/blob/v0.1.9/Documentation/Steam.md)
