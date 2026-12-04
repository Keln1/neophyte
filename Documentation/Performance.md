# Performance on Apple Silicon

Neophyte is focused on one game. Its runtime includes changes to Wine’s
fullscreen focus handling and mouse input. We have no matched CrossOver
frame-time capture for Warframe, so there is no measured FPS, stutter, or
input-latency advantage to report.

## Metal HUD samples

Three short samples from Neophyte on an Apple M5. This run explored Metal
backends inside Neophyte. The second attempted Metal 4 sample did not return
enough continuous HUD readings and was discarded. These spot checks do not
establish which backend is faster in gameplay.

![Three short Metal HUD samples from Neophyte](Media/metal-hud.png)

| Backend | HUD FPS | Sample duration | Frames |
| --- | ---: | ---: | ---: |
| Metal 4 | 107.0 | 11.34 s | 1213 |
| Metal 3 | 116.0 | 11.43 s | 1326 |
| Metal 3 | 110.0 | 10.32 s | 1135 |

[Sample data](Media/metal-hud-samples.tsv)

## CrossOver comparison

| Metric | Measurement |
| --- | --- |
| Average FPS | Pending matched capture |
| 1% low FPS | Pending matched capture |
| Stutters per minute | Pending matched capture |
| Input-to-display latency | Pending hardware measurement |

For a head-to-head run, use the same Mac, Warframe build, graphics API,
resolution, presets, render scale, refresh rate, and FPS cap. Record the same
route in the same scene. Alternate between launchers and capture at least
three runs per launcher. Keep individual frame times and publish all runs
with the settings and tool versions.

See the [full benchmark protocol](Benchmark.md) and
[fullscreen and input engineering notes](ExclusiveFullscreen.md).

## Analyze frame-time exports

Export one CSV per run with a `frame_ms` column containing positive presented
frame durations in milliseconds. Use a consistent capture window across runs.
The analyzer returns a Markdown table with each run's mean FPS, slowest-1%
FPS, and count of individual frames above 50 ms per minute. The threshold is
configurable. This counts long frames individually, including consecutive ones.

```sh
python3 Tests/compare-frame-times.py \
  --neophyte neophyte-1.csv neophyte-2.csv neophyte-3.csv \
  --crossover crossover-1.csv crossover-2.csv crossover-3.csv
```
