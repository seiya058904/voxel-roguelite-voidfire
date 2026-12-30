"""Generate isolated simulation-only copies. Every version runs the same 24 routes."""
from pathlib import Path
from statistics import median
import csv
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
run = ROOT / "output/v2/checks" / sys.argv[2]
run.mkdir(parents=False, exist_ok=False)
variants = [
    # width, depth, speed, acceleration, stop, reverse
    (64, 42, 7.125, 78, 95, 120),
    (64, 42, 7.125, 116, 151, 171),
    (64, 42, 7.80, 121, 158, 168),
    (68, 46, 7.80, 121, 158, 168),
    (72, 48, 7.80, 121, 158, 168),
    (72, 48, 8.40, 131, 170, 182),
]
for i, (width, depth, speed, up, stop, reverse) in enumerate(variants):
    base = run / f"v{i}"
    target = base / "battle"
    target.mkdir(parents=True)
    (base / "project.godot").write_text('config_version=5\n[application]\nconfig/name="Voidfire motion trials"\n')
    for source in (ROOT / "game/battle").glob("*.gd"):
        text = source.read_text(encoding="utf8")
        changes = {
            "world.gd": {
                "const ARENA := Vector2(68,46)": f"const ARENA := Vector2({width},{depth})",
                "const ACCELERATION := 121.0": f"const ACCELERATION := {up}.0",
                "const BRAKE := 158.0": f"const BRAKE := {stop}.0",
                "const REVERSE := 168.0": f"const REVERSE := {reverse}.0",
            },
            "build.gd": {"const BASE_SPEED := 7.8": f"const BASE_SPEED := {speed}"},
        }
        for old, new in changes.get(source.name, {}).items():
            assert text.count(old) == 1, (source, old)
            text = text.replace(old, new)
        (target / source.name).write_text(text, encoding="utf8")
    path = run / f"v{i}.log"
    env = {**os.environ, "APPDATA": str(run / "profile")}
    with path.open("wb") as log:
        subprocess.run([sys.argv[1], "--headless", "--path", base, "--script",
                        Path(__file__).with_suffix(".gd")], env=env, stdout=log, stderr=subprocess.STDOUT,
                       check=True, timeout=100)
    data = path.read_text(encoding="utf8")
    assert "ERROR" not in data and "WARNING" not in data, data[:800]
    for line in data.splitlines():
        if line.startswith(("CASE", "DRIVE")):
            print(line)
    rows = list(csv.DictReader(line[5:] for line in data.splitlines() if line.startswith("ROWS ")))
    assert len(rows) == 24
    for wave in [1, 13]:
        group = [row for row in rows if int(row["wave"]) == wave]
        med = {k: round(median(float(row[k]) for row in group), 3)
               for k in ["first_kill", "first_cell", "kills", "payout", "travel", "peak"]}
        print(wave, med, "total hits (hp)", sum(int(row["damage"]) for row in group),
              "cleared", sum(float(row["time"]) >= (25 if wave == 1 else 31) for row in group), flush=True)
