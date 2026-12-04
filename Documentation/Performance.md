# Performance on Apple Silicon

## Owner playtest

Test machine: **MacBook Pro with Apple M5**.

| Launcher | Approximate FPS reported by the project owner |
| --- | ---: |
| CrossOver | ~40 |
| Neophyte | 90+ |

The figures are a playtest observation. The scene, graphics settings, and
frame-time traces for a controlled comparison are unavailable. Matched
average FPS, 1% lows, stutters, and input latency remain unmeasured.

The owner also reported stable gameplay in the latest test. Neophyte's
Wine patches address fullscreen focus and display restoration and use a
raw HID mouse input path for Warframe mouselook.

## Repeatable CrossOver comparison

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
