# Neophyte

Warframe launcher for Mac. Experimental community build for Apple Silicon on
macOS 27 with Rosetta.
The bundled open-source Wine runtime is built from published CodeWeavers
sources. Wine sources, local patches, and build scripts accompany this disk
image. This build is ad-hoc signed for local testing.

1. Copy Neophyte.app to Applications and open it.
2. Click **Get Apple Runtime**. The app opens Apple Developer Downloads in
   your browser. Sign in if prompted, review Apple’s terms, and download the
   Evaluation Environment for Windows Games to **Downloads**. Neophyte
   detects the completed DMG and imports it automatically. If you already
   have the image or your browser saves to a different folder, click
   **Choose DMG…** and select that file.
3. Click download and install to fetch Warframe.msi directly from Digital
   Extremes, or select an official MSI or EXE. The offline EXE requires all of
   Digital Extremes' accompanying .bNN files in the same folder.
4. Click **Play** to open the official launcher. Open its gear menu and set
   **Graphics API → DirectX 12** before pressing **Play** in that launcher.

The application stores an independent Wine prefix under Application Support.
The disk image contains no game files or proprietary Apple runtime. A new
game installation needs the storage listed at
https://www.warframe.com/en/download.

The classic launcher may rely on Wine Gecko for its news panel. Build logs
and launch logs are stored in the application's private data directory.

## Updates

Starting with 1.0, Neophyte checks GitHub Releases through Sparkle. Use
**Neophyte → Check for Updates…** to check immediately. Enable **Automatic
Updates** in Settings if you want Neophyte to download releases in the
background and normally install them when the app quits. Updates replace
the macOS app and leave the Warframe data folder in place.
