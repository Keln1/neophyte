# Exclusive DX12 fullscreen and performance

The evaluation keeps the game's `MODE_FULLSCREEN` preference. The game log
from the reported run showed the DX12 swap chain leaving fullscreen at focus
loss. On activation it restored the window while display changes were still
arriving, and reset and resized the swap chain again. The MacDriver now
queues the display reconciliation ahead of the minimize completion and
restore events. The change retains the game's exclusive display mode and the
existing high-precision mouse path. A repeated Alt+Tab and wake-from-sleep
check is still needed. The current build started in exclusive 1920×1200 at
120 Hz, confirmed by the game's DX12 log, and Metal HUD frame logging was
observed while rendering.

## Recall changes and the Warframe runtime

The Recall MacDriver changes are carried as source patches. An independent
fix from [Recall 878223c](https://github.com/AsherJN/recall/blob/878223c44cb9edbb3da8c0fb76ff93a3f321353d/patches/wine-ntdll-syscall-log.patch)
was adapted for Wine's thread exit path. MSync stores a shared-semaphore
index in the alert field. Treating that index as a Unix file descriptor could
close an unrelated descriptor.

Recall's DXMT pacing and shader-compilation changes operate in its
Open Source Direct3D renderer. The evaluation uses Apple's D3DMetal for
Warframe's Direct3D 12 path. The current patch set changes the Wine layer
and leaves D3DMetal's rendering policy to Apple. Game Mode would require
validation on the actual Wine game process and is not included in this change.

## MSync event round-trip on the M5

`Tests/compare-sync.sh` uses separate Wine prefixes and alternates the order
of the profiles. Two threads exchange auto-reset events with alertable
Win32 waits. Each result is one run of 20,000 round trips after a 1,000-round
warmup. The benchmark checks Wine's MSync startup message.

| Mode | Run 1 | Run 2 | Run 3 | Run 4 | Run 5 | Median |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Default waits, µs | 39.515 | 35.320 | 34.142 | 33.365 | 33.129 | 34.142 |
| MSync, µs | 20.801 | 10.013 | 10.892 | 11.339 | 13.309 | 11.339 |

The median is about 67% lower for this synthetic event round trip. It
measures synchronization, not mouse-to-display latency or in-game FPS.
With MSync enabled the runtime passed Win32 tests on both architectures,
the official CDN HTTPS check, and the DX12 render-target readback through
D3DMetal. MSync is enabled for the isolated Warframe prefix. To compare the default
waits, close the game and launcher, stop this prefix's Wine server, and launch
the same scenario with `WARFRAME_MSYNC=0`. Keep resolution, FPS cap, VSync, DLSS
mode, and power state matched between runs.

`BuildScripts/evaluate-warframe.sh play --hud` enables Apple's Metal
Performance HUD and frame logging for that launch. Normal play leaves
instrumentation off. Record a repeatable scene to compare present intervals
and tail frame times before reporting an FPS change.
[Apple Metal performance documentation](https://developer.apple.com/documentation/xcode/monitoring-your-metal-apps-graphics-performance)

## Delayed minimize after a quick return

A later gameplay log showed focus returning before Wine delivered the
minimize from the previous fullscreen exit. The Warframe MacDriver patch
now reverses a minimize received during that exit if the application has
already become active. It keeps the queued restore event and leaves normal
inactive-window minimization intact. This is a targeted change for the
Warframe mouselook profile. It is included in Warframe Mini 0.1.1 and still
needs an in-game check of the first fast Alt+Tab.

## Retina geometry at startup

The affected run reported a 1512×982 logical monitor before creating a
1920×1200 fullscreen swap chain. The local evaluation prefix now uses native
Retina coordinates and starts at 3024×1964, the panel's native resolution.
The next run reported 3024×1964 for both the monitor and the exclusive
DX12 swap chain. The prior video settings are backed up under
`.build/warframe-evaluation/backups/retina-launch`.

Recall's Win32u DPI support confines the 192-DPI UI adjustment to
`Launcher.exe` when this profile uses Retina coordinates. A Win32 probe
reported 192 DPI for that executable name and 96 DPI for the same probe
under another name. The classic launcher remains the default. The modern
CEF launch has still produced a white window in visual testing.
