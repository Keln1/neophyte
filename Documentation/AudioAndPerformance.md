# Audio and performance check

## USB EarPods

Warframe Mini and the recent CrossOver run both report XAudio2 stereo output
at 44,100 Hz on the same USB EarPods. macOS reports a two-channel 44,100 Hz
default output. The Mini DLL load trace shows the game's native
`Tools/Windows/x64/xaudio2_9redist.dll` with Wine's `mmdevapi.dll`. The available
local EE.cfg files contain no per-category audio overrides. In-game account
settings and the audible output were not captured for a level-matched
comparison.

A WASAPI endpoint probe is available as `Tests/test-wine.sh audio`. It reads
the selected output format without playing sound. A format match alone
cannot identify a tonal difference. The stereo setup provides no evidence
for enabling the unrelated SpatialAudio downmix patch.

## Warframe FPS

The normal 1920×1200 test run selected 60 Hz. In the previous exclusive
fullscreen check the same resolution worked at 120 Hz. The display refresh
rate and submitted frame rate are different quantities.

The attempted DLSS Quality versus Performance test was inconclusive.
Warframe created the requested Performance context at startup, then restored
the Quality context when its profile loaded. The script restored EE.cfg
byte for byte and now rejects a DLSS run if the final applied preset differs.

Apple documents `D3DM_MTL4` in the Evaluation Environment readme. It switches
the D3DMetal Direct3D 12 path between Metal 4 and Metal 3 on this Mac.
`Tests/compare-upscaling.py --compare metal` alternates the backends and uses
frame counters from Apple's Metal Performance HUD during a short unattended
window. The benchmark saves only timing counters and renderer settings.
It does not estimate combat FPS, input latency or 1% lows.
