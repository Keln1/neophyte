# Runtime research and validation

## Host sampled on 2026-12-04

- MacBook Pro Mac17,2, Apple M5, 10 CPU cores, 10 GPU cores and 16 GB unified memory.
- macOS 27.2.1 (26B131), macOS 27.2 SDK and Xcode 27.2 (27B52).
  The system selection points at Command Line Tools. Xcode was checked using a
  command-local developer directory.
- `arch -x86_64 /usr/bin/true` passed. The native Metal probe reported Metal 4,
  unified memory, a recommended working set of 12,713,115,648 bytes, and hardware
  support for both MetalFX spatial and temporal scaling. Warframe's use of MetalFX
  remains unverified.
- An existing Steam copy in a CrossOver bottle occupied about 51 GiB in a
  read-only inventory. The independent Warframe MSI came from
  `https://content.warframe.com/dl/Warframe.msi` and was about 101 MiB.
  Its SHA-256 was
  `d6c37ae5bc98fa4715871c8e7a338e628295cdcf415d225a1e683bec46111dae`.
  The free space during development was about 43–49 GiB. Digital Extremes
  specifies 75 GB of available storage. The published PC patch index lists
  44.1.4.1. The installer and the running game have separate version identities.
  [Official download and system requirements](https://www.warframe.com/en/download) ·
  [PC patch notes](https://www.warframe.com/en/patch-notes/pc)

## Recall source review

Reviewed [Recall 878223c](https://github.com/AsherJN/recall/tree/878223c44cb9edbb3da8c0fb76ff93a3f321353d).
Its native app installs a pinned runtime, maintains an isolated prefix and
launches the vendor's launcher. The portable scripts compile the CodeWeavers
Wine sources, apply hash-checked patches, assemble a relocatable runtime and
sign the application. Recall's MacDriver patches cover window activation,
capture, fullscreen transitions and dispatch of relative mouse input. Its
IOHID callback path filters for mouse elements, tracks device lifetime and
coordinates raw motion with focus and macOS pointer events. That code must be
validated with Warframe's Raw Input registration, focus behavior and physical
mouse hardware before adoption. The Wine MacDriver already has separate
Win32 and Cocoa clipboard files, which supply the starting point for a
Unicode round-trip test.

Recall's DXMT presentation, pipeline cache, DX11 shaders and DLSS stand-in
are tied to its renderer. The useful artifacts for this project are the Wine
build inputs, source review of lifecycle and MacDriver patches, and the
measurement procedure. Recall distinguishes the Wine loader's bundle from the
GUI bundle for Game Mode. This needs a fullscreen game process check on the
target host. Recall's wineserver and ntdll performance fixes require their own
baseline and regression checks. MSync and ESync are left unforced for the initial
runtime. In a disposable source copy, the canvas, mouselook, directory
boolean and Mac activation patches applied in that order. This checks source
context only. The baseline uses the stock input path.

## Graphics and distribution gates

[WineHQ 11.23](https://www.winehq.org/news/2026112701) introduces ARM64 macOS
support. The first baseline uses the Wine subtree from the
[CodeWeavers 26.3.0 source release](https://www.codeweavers.com/crossover/source)
because its x86-64 Wine path includes Apple graphics integration points and
matches Recall's patch base. It runs under Rosetta with Wine's i386-on-x86-64
WoW64 path. [Stepover](https://github.com/rudolphh/stepover) provides a second
open example of validating D3DMetal against Wine from published sources.

[Apple's Game Porting Toolkit 4 overview](https://developer.apple.com/games/game-porting-toolkit/)
describes DX12 evaluation, Metal 4, upscaling and profiling. Those platform
capabilities must be measured independently in Warframe. Vendor DLLs must come
from an authorized Apple image. The import retains Apple's license and
acknowledgements. Distribution permission depends on that version's
license and the chosen packaging. The build retains Wine and FreeType license
files and the exact source downloads. A release must include corresponding
source and the notices for every bundled component.

The official GPTK Evaluation Environment 4.0 beta 3 image was downloaded from
Apple Developer on this machine. The import reported D3DMetal 4.0b3, signed by
Apple, and retained its license and acknowledgements.
The image SHA-256 was
`afa311da371f5b6dd970b45378a3d3df567cc9e535818f56f9b3f9d4c9537c1d`.
The accompanying Apple agreement (EA18380) limits local use to game
development, testing or evaluation on Apple hardware and limits redistribution
to non-commercial purposes under the agreement.

On this Mac, Wine 11.0 from the CodeWeavers source archive passed both
Win32 registry round trips (32-bit and 64-bit) after being copied to a
temporary location. The GnuTLS variant returned HTTP 200 on the Warframe
CDN's MSI endpoint. Under DX12 the test submitted a render target clear
and verified the GPU readback. The dynamic loader trace showed the Apple
D3DMetal framework in the staged runtime copy. This verifies functional
translation of a small GPU workload. Game presentation and performance
still need separate evidence.

The official MSI installed Launcher.exe in a project-owned prefix. To reduce
disk use, APFS cloned only the existing installation's `Cache.Windows` into
the new prefix. No original files are linked into the new prefix through
writable hard links. The launcher started its CEF subprocesses and got an
HTTP 200 response for its startup check. Its first window was reported blank.
An application-specific Wine override disabled `dwrite` and `libglesv2` for
`Launcher.exe`, based on [Warzag's Wine prefix configuration](https://github.com/MAlMazrou/warzag/blob/8a941d114b88c280559f54b85a33f575af767436/Sources/WineKit/PrefixTemplate.swift).
With the test install directory set to the independent cache, the launcher
then got through the EULA, downloaded the official `Warframe.x64.exe`,
and completed the patch and preprocessing phases. The updated client was then
started with the same `-graphicsDriver:dx12 -cluster:public` options that the
vendor invokes for preprocessing, with the regular login flow. The game log
reported D3D12 SDK 619, ID3D12Device1 and ID3D12Device2, and a 1512×982 DX12 swap
chain. The dynamic loader trace for the game process matched the Apple
D3DMetal 4.0b3 framework. The sign-in flow reached its new-device prompt.
The app has not completed gameplay, MetalFX, Raw HID, clipboard, fullscreen,
Game Mode or performance acceptance checks. The baseline leaves GnuTLS disabled. A separate Wine variant links
Schannel to a locally built GnuTLS dependency stack. The automated test
makes an HTTPS HEAD request to the official Warframe CDN with normal Windows
certificate validation. Game-specific HTTPS, audio and input remain
separate acceptance checks. Keep GPU timing, frame pacing, clipboard,
fullscreen, Game Mode and MetalFX unverified until there is direct evidence.

For game comparisons use identical resolution, preset, FPS cap, display,
power state, scenario and renderer settings. Capture cold and warm runs in
separate groups, repeat at least three times per configuration and retain
frame timings and tool versions. Report average FPS, tail frame times and
stalls from the traces. Input latency needs an external measurement setup or
an appropriate instrumented fixture. This workspace has no game
performance measurements yet.
