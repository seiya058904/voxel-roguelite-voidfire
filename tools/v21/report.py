"""Summarise every launch in a series without trimming the slowest frames.

python tools/v21/report.py output/v2/runs Series [--save folder/traces.zip]
python tools/v21/report.py folder/traces.zip Series
"""
import argparse
import csv
import io
import json
import math
import re
from collections import defaultdict
from pathlib import Path
from statistics import mean
from zipfile import ZIP_DEFLATED, ZipFile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source", type=Path)
parser.add_argument("series")
parser.add_argument("--save", type=Path)
args = parser.parse_args()
if not re.fullmatch(r"[A-Za-z0-9_-]+", args.series):
    parser.error("Use the series name passed to pairs.ps1")

files = {}
if args.source.is_dir():
    for d in args.source.glob(args.series+"-*"):
        for item in d.rglob("*"):
            if item.name=="overlap-ms.txt":
                raise ValueError(f"Concurrent rendering during {d.name}")
            if item.name in ("run.json","lotus.csv","moon.csv","process.csv","switch.csv","launch.txt"):
                files[d.name+"/"+item.name] = item.read_bytes()
            elif item.name == "game.log":
                clean = [line for line in item.read_text(encoding="utf-8").splitlines()
                         if line.startswith(("SCREEN ", "TOUR ", "SWITCH ", "FIXTURE ", "SCENERY ",
                                             "D3D12 ", "Godot Engine ", "EFFECTIVE ", "REPLAY "))]
                files[d.name+"/game.log"] = "\n".join(clean).encode()
else:
    with ZipFile(args.source) as archive:
        for name in archive.namelist():
            if name.startswith(args.series+"-"):
                files[name] = archive.read(name)
if not files:
    raise SystemExit("No matching measurements")

folders = sorted({k.split("/")[0] for k in files})
slots = defaultdict(list)
identities = {}
for folder in folders:
    prefix,case,rate,slot = folder.rsplit("-",3)
    if prefix != args.series or case not in ("switch","wide","scene","pressure","campaign"):
        raise ValueError(f"Unexpected launch {folder}")
    if folder+"/overlap-ms.txt" in files:
        raise ValueError(f"Concurrent rendering during {folder}")
    slots[case,rate].append(slot)
    lines = files[folder+"/launch.txt"].decode("utf-8-sig").splitlines()
    if not lines[0].startswith(f"cap={rate} driver=d3d12 audio=Dummy options="):
        raise ValueError(f"Incorrect cap, driver or audio in {folder}")
    # Hold options and external tools fixed across editions. Only the release
    # executable and pack can differ, and each must be stable within an edition.
    checks = {(case,rate):lines[0]}
    for line in lines[1:]:
        digest,name = line.split(None,1)
        if not re.fullmatch("[a-fA-F0-9]{64}",digest):
            raise ValueError(f"Invalid hash in {folder}")
        scope = slot[-1] if name in ("Voidfire.pck","Voidfire.exe") else "shared"
        checks[scope,name] = digest.lower()
    names = [line.split(None,1)[1] for line in lines[1:]]
    if case in ("campaign","pressure"):
        valid = names == ["Voidfire.exe","Voidfire.pck"]
    else:
        script = "switch.gd" if case == "switch" else "tour.gd"
        valid = len(names)==3 and names[0].endswith(".exe") and names[1:] == ["Voidfire.pck",script]
        checks["editor",case] = names[0]
    if not valid:
        raise ValueError(f"Incomplete identities in {folder}")
    for key,value in checks.items():
        if identities.setdefault(key,value) != value:
            raise ValueError(f"Mismatched {key} in {folder}")
for (case,rate),order in slots.items():
    expected = ["1A","2B"] if case == "campaign" else ["1A","2B","3B","4A"]
    if order != expected:
        raise ValueError(f"Incomplete {case} {rate} pair: {order}")

def pct(seq, p):
    return sorted(seq)[math.ceil(p*len(seq))-1]

def metric(seq):
    return "/".join(f"{pct(seq,p):.3f}" for p in (.95,.99,.999,1))

def read_table(name):
    return list(csv.DictReader(io.StringIO(files[name].decode("utf-8-sig"))))

def numbers(rows, key, factor=1):
    return [float(row[key])/factor for row in rows]

totals = defaultdict(list)
for folder in folders:
    case,rate,slot = folder.rsplit("-",3)[-3:]
    edition = slot[-1]
    before = folder+"/"
    proc = read_table(before+"process.csv")
    times = numbers(proc,"ms",1000)
    cpu = numbers(proc,"cpu_ms",1000)
    peaks = numbers(proc,"peak_working_bytes",2**20)
    mem = numbers(proc,"working_bytes",2**20)
    private = numbers(proc,"private_bytes",2**20)
    peak_at = times[peaks.index(max(peaks))]
    start = next(i for i,t in enumerate(times) if t >= min(times[-1]/2,12))
    cores = (cpu[-1]-cpu[start]) / (times[-1]-times[start])
    print(f"{folder}: {times[-1]:.2f}s CPU={cpu[-1]:.3f}s after {times[start]:.2f}s={cores*100:.2f}% "
          f"peak={max(peaks):.2f}@{peak_at:.2f}s sampled={max(mem):.2f} end={mem[-1]:.2f} private={max(private):.2f}")
    log = files[before+"game.log"].decode()
    if case=="switch":
        if "SWITCH PASS" not in log: raise ValueError(folder)
        data = read_table(before+"switch.csv")
        if len(data) != 124: raise ValueError(folder)
        for prefix in ("atlas","map","start","warning","blast"):
            rows = [row for row in data if row["action"].startswith(prefix)]
            values = numbers(rows,"ms")
            print(f"  {prefix} first={values[0]:.3f} {metric(values)} compile={sum(numbers(rows,'draw_compiles')):.0f}")
        print("  rest", [(r['nodes'],r['resources'],r['vram_mib']) for r in data if r["action"]=="rest"])
        continue
    if case in ("wide","scene"):
        if "TOUR PASS" not in log or f"MSAA=2 cap={rate} visible=true wide=true" not in log:
            raise ValueError(folder)
        for stage in ("moon","lotus") if case=="wide" else ("lotus",):
            data = read_table(before+stage+".csv")
            frame = numbers(data,"interval_ms")
            print(f"  {stage} first={frame[0]:.3f} {metric(frame)} kills={data[-1]['kills']} hp={data[-1]['hp']} "
                  f"enemies={mean(numbers(data,'foes')):.2f}/{max(numbers(data,'foes')):.0f} "
                  f"video={max(numbers(data,'vram_mib')):.2f} draws={mean(numbers(data,'draws')):.1f}")
            totals[(case,rate,stage,edition)].extend(data)
    else:
        obj = json.loads(files[before+"run.json"])
        if obj["mode"] != ("pressure" if case=="pressure" else "normal") or obj["frames"] != len(obj["frame_us"]):
            raise ValueError(folder)
        if case=="pressure" and obj["crowd_floor"]!=120: raise ValueError(folder)
        if case=="campaign" and obj["phase"]!="CLEARED": raise ValueError(folder)
        frame = [x/1000 for x in obj["frame_us"]]
        print(f"  {metric(frame)} kills={obj['kills']} hp={obj['hp']} enemies={obj['peak_crowd']} "
              f"video={obj['video_peak_mib']:.2f} mode={obj['mode']} steps={obj['steps']}")
        totals[(case,rate,"exe",edition)].extend({"interval_ms":t} for t in frame)

print("case cap stage edition frames fps p95/p99/p99.9/max over16.667/25/33.333 cpu50/95 gpu50/95")
for key, data in sorted(totals.items()):
    frame = numbers(data,"interval_ms")
    over = "/".join(str(sum(t>k for t in frame)) for k in (1000/60,25,1000/30))
    view = []
    if key[2]!="exe":
        for unit in ("cpu","gpu"):
            times = numbers(data,"viewport_"+unit+"_ms")
            view.append(f"{pct(times,.5):.3f}/{pct(times,.95):.3f}")
    print(*key,len(data),f"{1000/mean(frame):.3f}",metric(frame),over,*view)

if args.save:
    with ZipFile(args.save, "x", compression=ZIP_DEFLATED, compresslevel=9) as out:
        for k,v in sorted(files.items()):
            out.writestr(k,v)
