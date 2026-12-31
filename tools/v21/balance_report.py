"""Compare paired tools/v2/passages.gd logs from two checkouts. No render timing."""
import csv
from itertools import product
from pathlib import Path
from statistics import median
import sys


def read(path):
    lines = Path(path).read_text(encoding="utf-8-sig").splitlines()
    assert lines[-1].startswith("PASSAGES ") and lines[-1].endswith(" errors=0")
    runs = {}
    for row in csv.DictReader(line[4:] for line in lines if line.startswith("ROW ")):
        key = tuple(int(row[key]) for key in ("seed", "site", "opener"))
        waves = runs.setdefault(key, [])
        assert int(row["wave"]) == len(waves) + 1 and (not waves or waves[-1]["phase"] == "SHOP")
        waves.append(row)
    assert runs.keys() == set(product((41037, 40211, 59091), range(6), range(3)))
    for rows in runs.values():
        assert rows[-1]["phase"] == "LOST" or (len(rows) == 15 and rows[-1]["phase"] == "CLEARED")
    return runs


def report(path, runs, paired):
    wins = {key: rows for key, rows in runs.items() if rows[-1]["phase"] == "CLEARED"}
    print(path, "waves", sum(map(len, runs.values())), "clears", len(wins))
    for key, rows in runs.items():
        if key not in wins:
            print("loss", key, len(rows), rows[-1]["wave_s"])
    for opener in range(3):
        third = [rows[2] for key, rows in runs.items() if key[2] == opener and len(rows) >= 3]
        injury = [int(row["injury"]) for row in third]
        print("opener", opener, "wave 3 n / median / total / max injury",
              len(third), median(injury), sum(injury), max(injury))
    # Compare spending over the same 14 stops, excluding unmatched endings.
    complete = [runs[key] for key in sorted(paired)]
    print("paired", len(complete))
    for field in ("spent", "rerolls"):
        totals = [sum(int(row[field]) for row in rows[:-1]) for rows in complete]
        print(field, "median / total", median(totals), sum(totals))
    for name, metric in (
        ("first six", lambda rows: next(int(r["wave"]) for r in rows if len(r["mounts"].split("|")) == 6)),
        ("tier III guns at end", lambda rows: rows[-1]["mounts"].count(".3")),
        ("coins at end", lambda rows: int(rows[-1]["coins"])),
        ("HP at end", lambda rows: int(rows[-1]["hp"])),
        ("simulated duration", lambda rows: float(rows[-1]["sim_s"])),
    ):
        values = [metric(rows) for rows in complete]
        print(name, "min / median / max", min(values), median(values), max(values))
    for wave in (6, 10, 15):
        entries = [rows[wave-1] for rows in complete]
        tiers = sum(row["mounts"].count(".3") for row in entries)
        stacks = sum(int(part.split(".")[1]) for row in entries for part in row["modules"].split("|") if part)
        print("wave", wave, "total tier III guns / upgrade stacks", tiers, stacks)
    for site in range(6):
        subset = [runs[key] for key in sorted(paired) if key[1] == site]
        local = sum(int(rows[12]["local_kills"]) for rows in subset)
        total = sum(int(rows[12]["kills"]) for rows in subset)
        print("site", site, "n / wave 13 local % / last wave injury / guardian seconds",
              len(subset), round(100*local/total, 2), median(int(rows[-1]["injury"]) for rows in subset),
              round(median(float(rows[-1]["chief_s"]) for rows in subset), 3))


if __name__ == "__main__":
    old, new = sys.argv[1:]
    a, b = read(old), read(new)
    paired = {key for key in a if a[key][-1]["phase"] == b[key][-1]["phase"] == "CLEARED"}
    for path, data in ((old, a), (new, b)):
        report(path, data, paired)
