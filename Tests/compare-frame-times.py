#!/usr/bin/env python3
"""Compare exported frame durations from matched Warframe capture runs."""

import argparse
import csv
import math
import statistics
from pathlib import Path


def summarize(path, stutter_ms):
    with path.open(newline="") as capture:
        reader = csv.DictReader(capture)
        if "frame_ms" not in (reader.fieldnames or []):
            raise ValueError(f"{path}: missing frame_ms column")
        durations = [float(row["frame_ms"]) for row in reader]
    if len(durations) < 100 or any(not math.isfinite(n) or n <= 0 for n in durations):
        raise ValueError(f"{path}: expected at least 100 positive, finite frame durations")
    seconds = sum(durations) / 1000
    slow_frames = sorted(durations, reverse=True)[:math.ceil(len(durations) * 0.01)]
    return (
        len(durations),
        seconds,
        len(durations) / seconds,
        1000 / statistics.mean(slow_frames),
        sum(n > stutter_ms for n in durations) * 60 / seconds,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--neophyte", nargs="+", required=True, type=Path)
    parser.add_argument("--crossover", nargs="+", required=True, type=Path)
    parser.add_argument("--stutter-ms", type=float, default=50.0)
    args = parser.parse_args()
    if not math.isfinite(args.stutter_ms) or args.stutter_ms <= 0:
        parser.error("--stutter-ms must be positive and finite")
    if len(args.neophyte) != len(args.crossover):
        parser.error("provide the same number of matched runs for each launcher")

    try:
        results = {
            label: [summarize(path, args.stutter_ms) for path in paths]
            for label, paths in (("Neophyte", args.neophyte), ("CrossOver", args.crossover))
        }
    except (OSError, ValueError, TypeError) as error:
        parser.error(str(error))

    print(f"Stutter threshold: > {args.stutter_ms:g} ms per frame")
    print("| Launcher | Run | Frames | Seconds | Average FPS | 1% low FPS | Stutter frames/min |")
    print("| --- | ---: | ---: | ---: | ---: | ---: | ---: |")
    for label, runs in results.items():
        for number, (frames, seconds, average, low, stutters) in enumerate(runs, 1):
            print(f"| {label} | {number} | {frames} | {seconds:.2f} | {average:.2f} | {low:.2f} | {stutters:.2f} |")


if __name__ == "__main__":
    main()
