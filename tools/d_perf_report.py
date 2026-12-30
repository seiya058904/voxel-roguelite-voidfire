"""Read the stage-D diagnostic traces. No gameplay throughput gates use these runs."""
import csv
import hashlib
import re
import statistics as stats
import sys
from pathlib import Path


def rows(file):
    with file.open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream))


def summarize(folder):
    for version in ("0.1.3", "0.2.0"):
        data = rows(folder / f"cpu-{version}.json.csv")
        print(version, "CPU + viewport", len(data))
        for name in ("post_gap_us", "step_us", "process_us", "canvas_us", "draw_us",
                     "viewport_gpu_ms", "primitives", "draw_calls"):
            values = [float(x[name]) for x in data]
            if name == "step_us":
                values = [n for n in values if n]
            print(name, f"mean={stats.mean(values):.3f}", f"median={stats.median(values):.3f}")
        profile = (folder / f"gpu-{version}.log").read_text(encoding="utf-8")
        for label in ("total ", "Depth Pre-Pass: ", "SpotLight Shadows: ", "Opaque Pass: ",
                      "3D Transparent Pass: ", "CanvasItems: "):
            times = re.findall(label+r"([0-9.]+)ms", profile)[2:]
            print(label.strip(), "ms", len(times), f"{stats.mean(map(float, times)):.4f}")
        for mode in ("legacy", "clock"):
            data = rows(folder / f"{mode}-{version}.json.csv")
            zero = sum(float(x["dt"]) == 0 for x in data)
            print(mode, f"zero dt={zero}/{len(data)}")
            for name in ("fx_us", "particle_us", "pulse_us", "particles", "pulses", "glints"):
                values = [float(x[name]) for x in data]
                print(name, f"mean={stats.mean(values):.3f}", f"median={stats.median(values):.3f}")
    for trace in sorted(folder.glob("*shop-*.csv")):
        data = rows(trace)
        timings = rows(trace.with_suffix(".csv.timing"))
        if "redraws" not in timings[0]:
            continue
        print(trace.name, "title_us", data[0]["elapsed_us"])
        for event in ("FIGHT", "CHOICE", "SHOP"):
            i = next(i for i, x in enumerate(data) if x["phase"] == event)
            t = timings[i - 1]
            assert t["frame"] == data[i]["frame"]
            print(event, "frame", i, "delta_us", data[i]["delta_us"], "max_six_us",
                  max(int(x["delta_us"]) for x in data[i:i+6]), "redraws", t["redraws"],
                  "early_draw_us", t["first_ui_to_process_us"] if int(t["redraws"]) > 1 else "-",
                  "last_draw_us", t["canvas_us"])
    before, after = (rows(folder / f"ui-{case}.csv") for case in ("before", "after"))
    for view in sorted({x["view"] for x in before}):
        summary = []
        for source in (before, after):
            data = [x for x in source if x["view"] == view and int(x["frame"]) >= 12]
            assert len(data) == 188
            summary.extend(stats.median(int(x[key]) for x in data) for key in ("canvas_us", "draws"))
        print(view, "median draw_us + calls (before, after)", *summary)
        if (folder / f"ui-before-{view}.png").exists():
            images = [(folder / f"ui-{label}-{view}.png").read_bytes() for label in ("before", "after")]
            if images[0] != images[1]:
                raise ValueError(f"pixel check failed for {view}")
            print("identical PNG", hashlib.sha256(images[0]).hexdigest())


if __name__ == "__main__":
    summarize(Path(sys.argv[1]) if len(sys.argv) > 1 else Path("docs/phase-d/perf/raw"))
