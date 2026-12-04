#!/usr/bin/env python3
"""Compare Warframe rendering during a fixed, unattended period after startup."""

import argparse
import datetime as dt
import os
from pathlib import Path
import re
import signal
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
EVALUATION = ROOT / ".build/warframe-evaluation"
CONTROL = ROOT / "BuildScripts/evaluate-warframe.sh"
HUD = re.compile(rb"(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d+) wine\[(\d+):\d+\] metal-HUD: (\d+),")


def atomic_write(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as staged:
        staged.write(data)
        temporary = Path(staged.name)
    temporary.chmod(path.stat().st_mode & 0o777)
    temporary.replace(path)


def with_quality(data, quality):
    setting = b"Graphics.UpscaleQuality=" + quality.encode("ascii")
    changed, count = re.subn(rb"(?m)^Graphics\.UpscaleQuality=[^\r\n]*", setting, data)
    if count == 1:
        return changed
    if count:
        raise ValueError("Multiple Graphics.UpscaleQuality entries")
    marker = re.search(rb"(?m)^Graphics\.UpscaleMethod=UM_DLSS(\r?\n)", data)
    if not marker:
        raise ValueError("Select DLSS in the game before benchmarking.")
    return data[:marker.end()] + setting + marker.group(1) + data[marker.end():]


def game_open():
    processes = subprocess.check_output(["/bin/ps", "-Ao", "comm"])
    return any(b"Warframe.x64.exe" in line or b"Public/Tools/Launcher.exe" in line
               for line in processes.splitlines())


def sample_run(label, seconds, output, config, original, compare):
    environment = os.environ.copy()
    if compare == "metal":
        environment["WARFRAME_D3DM_MTL4"] = "1" if label == "METAL4" else "0"
        atomic_write(config, original)
    else:
        atomic_write(config, with_quality(original, f"UQ_{label}"))
    game_log = config.with_name("EE.log")
    with (output / "launch.log").open("wb") as stream:
        process = subprocess.Popen([CONTROL, "play", "--hud"], stdout=stream, stderr=subprocess.STDOUT, env=environment)
        try:
            time.sleep(seconds)
            if process.poll() is not None:
                raise RuntimeError(f"Warframe exited before sampling {label}.")
        finally:
            if process.poll() is None:
                subprocess.run([CONTROL, "stop"], stdout=stream, stderr=subprocess.STDOUT, check=False)
                process.wait(timeout=15)

    engine_events = []
    actual_quality = None
    for line in game_log.read_bytes().splitlines():
        if b'Creating "UM_DLSS"' in line:
            if match := re.search(rb'"(UQ_[A-Z_]+)"', line):
                actual_quality = match[1].decode("ascii")
        if any(event in line for event in (b'Using full-screen mode', b'Creating "UM_DLSS"', b'D3D12 SDK Version')):
            engine_events.append(line)
    (output / "engine-settings.log").write_bytes(b"\n".join(engine_events) + b"\n")
    if compare == "dlss" and actual_quality != f"UQ_{label}":
        raise RuntimeError(f"Warframe applied {actual_quality} instead of UQ_{label}.")

    log = EVALUATION / "warframe-game.log"
    rows = []
    for line in log.read_bytes().splitlines():
        match = HUD.search(line)
        if match:
            when, pid, frame = match.groups()
            rows.append((dt.datetime.fromisoformat(when.decode("ascii")), pid, int(frame)))
    if not rows:
        raise RuntimeError("The launch did not produce Metal HUD frame data.")

    end, pid, end_frame = rows[-1]
    stable = [row for row in rows if row[1] == pid and 0 <= (end - row[0]).total_seconds() <= 12]
    start, _, start_frame = stable[0]
    elapsed = (end - start).total_seconds()
    if elapsed < 8 or end_frame <= start_frame:
        raise RuntimeError("Not enough continuous Metal HUD samples.")
    fps = (end_frame - start_frame) / elapsed
    # Export timing counters only. The game log can include account details.
    (output / "frames.tsv").write_text("time\tframe\n" + "".join(
        f"{when.isoformat()}\t{frame}\n" for when, _, frame in stable))
    print(f"{label}\t{fps:.2f}\t{elapsed:.2f}\t{end_frame-start_frame}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seconds", type=int, default=44)
    parser.add_argument("--compare", choices=("dlss", "metal"), default="dlss")
    args = parser.parse_args()
    if args.seconds < 30:
        parser.error("--seconds must be at least 30")
    if game_open():
        parser.error("Close Warframe and its launcher first.")
    configs = list((EVALUATION / "prefix/drive_c/users").glob("*/AppData/Local/Warframe/EE.cfg"))
    if len(configs) != 1:
        parser.error("Expected one Warframe settings file in the evaluation prefix.")
    config = configs[0]
    original = config.read_bytes()
    output = Path(tempfile.mkdtemp(prefix="upscale-benchmark.", dir=ROOT / ".build"))
    (output / "EE.cfg.before").write_bytes(original)
    print(f"output\t{output}", flush=True)
    print("preset\thud_frames_per_second\tseconds\tframes", flush=True)

    def interrupted(signum, frame):
        raise KeyboardInterrupt

    signal.signal(signal.SIGTERM, interrupted)
    try:
        labels = ("METAL4", "METAL3", "METAL3", "METAL4") if args.compare == "metal" else (
            "QUALITY", "PERFORMANCE", "PERFORMANCE", "QUALITY")
        for index, label in enumerate(labels, start=1):
            run = output / f"{index}-{label.lower()}"
            run.mkdir()
            sample_run(label, args.seconds, run, config, original, args.compare)
    finally:
        atomic_write(config, original)


if __name__ == "__main__":
    main()
