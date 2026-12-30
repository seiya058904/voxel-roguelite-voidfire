"""Recompute release traces with Python 3, using the archived raw intervals."""
import csv
import json
import math
from pathlib import Path


def intervals(values):
    samples = sorted(values)
    if not samples or samples[0] <= 0 or not all(map(math.isfinite, samples)):
        raise ValueError("invalid interval")
    return (len(samples), round(1000.0 * len(samples) / sum(samples), 3),
            *[round(samples[math.ceil(q * len(samples)) - 1], 3)
              for q in (.5, .95, .99, .999, 1.0)])


def process(path):
    with path.open(encoding="utf-8-sig", newline="") as file:
        rows = list(csv.DictReader(file))
    peaks = [round(max(float(r[k]) for r in rows) / 2**20, 2)
             for k in ("peak_working_bytes", "private_bytes")]
    return (float(rows[-1]["ms"]) / 1000, float(rows[-1]["cpu_ms"]) / 1000, *peaks)


def check(path):
    data = json.loads(path.read_text(encoding="utf-8-sig"))
    if (data["mode"], data["phase"], data["seed"], data["shops"], data["wave"],
            data["boss_phases"]) != ("normal", "CLEARED", 41037, 14, 15, [0, 1, 2]):
        raise ValueError(f"Incomplete release campaign {path.name}")
    result = intervals([x / 1000.0 for x in data["frame_us"]])
    if result[0] != data["frames"] or abs(result[1] - data["average_fps"]) > .001:
        raise ValueError("sample count or average mismatch")
    print(path.name, result, "peak VRAM", round(data["video_peak_mib"], 2),
          "kills/HP/peak/level/choices", *(data[k] for k in ["kills", "hp", "peak_crowd", "level", "choices"]))


def main():
    traces = Path(__file__).resolve().parents[2] / "docs/v2/traces"
    print("Frames, FPS, ms at P50, P95, P99, P99.9, maximum")
    for release in ["v1", "v2"]:
        check(traces / (release + ".json"))
        print("sample wall s, process CPU s, peak working and private MiB", process(traces / (release + ".csv")))
    for name in ["bomb02", "bomb03"]:
        with (traces / (name + ".csv")).open(encoding="utf-8-sig", newline="") as file:
            rows = list(csv.DictReader(file))
        print(name, intervals([float(r["interval_ms"]) for r in rows]))
        for metric in ["viewport_cpu_ms", "viewport_gpu_ms"]:
            ms = sorted(float(r[metric]) for r in rows)
            print(metric, "P95", round(ms[math.ceil(.95 * len(ms)) - 1], 3))
        print("peak VRAM", round(max(float(r["vram_mib"]) for r in rows), 2))


if __name__ == "__main__":
    main()
