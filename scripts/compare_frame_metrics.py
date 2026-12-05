#!/usr/bin/env python3
"""Summarize and compare two guest-frame CSV captures."""

from __future__ import annotations

import csv
import math
import statistics
import sys
from pathlib import Path


def percentile(values: list[float], fraction: float) -> float:
    ordered = sorted(values)
    index = max(0, math.ceil(fraction * len(ordered)) - 1)
    return ordered[index]


def read_frame_times(path: Path) -> list[float]:
    with path.open(newline="", encoding="utf-8") as stream:
        rows = csv.DictReader(stream)
        if rows.fieldnames != ["frame", "monotonic_ns", "frame_time_us"]:
            raise ValueError(f"Invalid header in {path}")
        values = [float(row["frame_time_us"]) for row in rows]

    # The first row has no previous interval and is recorded as zero.
    values = [value for value in values if value > 0]
    if len(values) < 2:
        raise ValueError(f"Too few frames measured in {path}; capture at least 10 seconds.")
    return values


def summarize(path: Path) -> dict[str, float | int]:
    frame_times = read_frame_times(path)
    mean_us = statistics.fmean(frame_times)
    median_us = statistics.median(frame_times)
    slow_frames = sum(frame_time > 2 * median_us for frame_time in frame_times)
    return {
        "frames": len(frame_times),
        "duration_s": sum(frame_times) / 1_000_000,
        "average_fps": 1_000_000 / mean_us,
        "median_ms": median_us / 1000,
        "p95_ms": percentile(frame_times, 0.95) / 1000,
        "p99_ms": percentile(frame_times, 0.99) / 1000,
        "slow_frames": slow_frames,
        "slow_frame_rate_pct": 100 * slow_frames / len(frame_times),
        "max_ms": max(frame_times) / 1000,
    }


def main() -> int:
    if len(sys.argv) != 3:
        print(f"Usage: {Path(sys.argv[0]).name} <baseline.csv> <after.csv>", file=sys.stderr)
        return 2

    baseline = summarize(Path(sys.argv[1]))
    candidate = summarize(Path(sys.argv[2]))
    print("Metric                     Baseline    After")
    print("------------------------  ----------  ----------")
    for key, label, unit in (
        ("frames", "Frames", ""),
        ("duration_s", "Duration", " s"),
        ("average_fps", "Average FPS", " fps"),
        ("median_ms", "Median frame", " ms"),
        ("p95_ms", "Frame p95", " ms"),
        ("p99_ms", "Frame p99", " ms"),
        ("slow_frames", "Frames >2x median", ""),
        ("slow_frame_rate_pct", "Stutter rate", "%"),
        ("max_ms", "Max frame", " ms"),
    ):
        precision = ".0f" if key in ("frames", "slow_frames") else ".2f"
        base_value = format(baseline[key], precision)
        candidate_value = format(candidate[key], precision)
        print(f"{label:<24}  {base_value:>8}{unit:<2}  {candidate_value:>8}{unit}")

    fps_change = 100 * (candidate["average_fps"] / baseline["average_fps"] - 1)
    p95_change = 100 * (candidate["p95_ms"] / baseline["p95_ms"] - 1)
    print(f"\nAverage FPS (after vs. baseline): {fps_change:+.1f}%")
    print(f"Frame p95 (after vs. baseline): {p95_change:+.1f}%")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, KeyError) as error:
        print(f"Error: {error}", file=sys.stderr)
        raise SystemExit(1)
