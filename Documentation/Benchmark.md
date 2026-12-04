# Warframe benchmark protocol

Start after the standalone launcher has installed the official game in a
project-owned prefix and DX12 over D3DMetal has been verified. Record the
client build, Wine source hash and patches, D3DMetal build, macOS build,
display mode, capture tool versions and any synchronization mode. Use the
existing installation as a reference only if its settings and scenario can
be matched and its use for comparison has been authorized.

## Run matrix

- Use the same display and refresh mode, render and output resolution, FPS
  cap, graphics settings, VSync and scaling mode. Capture native rendering
  first. Test each verified scaling mode as a separate condition.
- Keep the same power source and power mode. Record memory pressure and
  thermal state at the start and end. Keep background activity comparable.
- Use the same route through a repeatable, manually played scenario. Include a
  fixed interval after gameplay begins, and record launcher start, login screen
  and scene-loading times separately. Keep login out of captures.
- Perform at least three runs per condition and alternate configurations where
  practical. Use a fresh, independent cache state for each cold run. Warm each
  configuration with the same route and count of pre-runs. Preserve installed
  game files and user settings.
- Repeat on battery and an external display as separate conditions when
  measuring their effects.

## Collection

Use Metal Performance HUD to identify the renderer and for spot checks. Use
Instruments Metal System Trace for presenting and GPU activity, Time Profiler
for CPU sampling, and macOS metrics for memory, thermal state and power when
available. Compare runs with the same instrumentation. Preserve raw timing
exports and record missed frames or capture overhead. Collect traces without
reading game memory, injecting code or automating gameplay.

Measure input-to-display latency separately using a hardware event marker and
high-speed footage. Use the same mouse polling setting, display mode and
visual response in each comparison. Report the distribution and the frame-rate
resolution of the camera.

## Reporting

Compute average FPS from total presented frames divided by the recorded
elapsed time. Report the 99th and 99.9th percentiles in milliseconds. If
reporting 1% and 0.1% low FPS, define them as 1000 divided by the mean
duration in milliseconds of the slowest 1% and 0.1% of frames respectively.
Report sample count, frame-time variance and individual run values. For
stutter counts, report both consecutive-event duration and the exact fixed
or relative threshold used. Keep warm and cold results separate, and
identify any unavailable power, GPU, input or thermal measurements.

## Current results

No Warframe performance captures are available. The native Metal probe
confirms hardware capability. The Wine smoke tests are functional tests.
