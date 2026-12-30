"""Read the saved Godot output. No game, editor, network or extra packages required."""

from collections import Counter
from itertools import product
import json
from pathlib import Path
from statistics import mean, median
import sys


ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
SEEDS = [41037 + 1707 * i for i in range(6)]
PATHS = ("pilot", "weave", "rim", "still")


def read(name):
    return [json.loads(line) for line in (ROOT / f"{name}.jsonl").read_text(encoding="utf-8").splitlines()]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def med(xs):
    data = list(xs)
    return f"{median(data):.2f}" if data else "—"


def won(row):
    return row["outcome"] == "CLEARED"


def paired_outcomes(pairs):
    return [sum(won(a) == x and won(b) == y for a, b in pairs)
            for x, y in ((True, True), (True, False), (False, True), (False, False))]


def campaign(name):
    data = read(name)
    require(Counter((r["seed"], r["start"], r["control"]) for r in data) ==
            Counter(product(SEEDS, range(3), PATHS)), f"Missing or duplicate case in {name}")
    for r in data:
        ledger = r["ledger"]
        require(r["income"] == r["coins"] + sum(ledger[k] for k in ("gun_cost", "mod_cost", "reroll_cost")),
                f"Wallet mismatch in {name}")
        require((won(r) and len(r["waves"]) == 15 and len(r["phases"]) == 3 and r["hp"] > 0)
                or (r["outcome"] == "LOST" and r["hp"] == 0), f"Incomplete run in {name}")
        require(all(1 <= len(w["rack"]) <= 6 and all(1 <= rank <= 3 for _, rank in w["rack"])
                    for w in r["waves"]), f"Illegal rack in {name}")
    moving = [r for r in data if r["control"] != "still"]
    print(f"\n{name}  通关  满架  获得Ⅲ  余血  全程承伤  胜局首领秒数")
    groups = [(path, [r for r in data if r["control"] == path]) for path in PATHS]
    groups += [(f"route-{n}", [r for r in moving if r["start"] == n]) for n in range(3)]
    groups.append(("moving", moving))
    for label, group in groups:
        print(label, f"{sum(map(won, group))}/{len(group)}", sum(r["six_at"] > 0 for r in group),
              sum(r["first_iii"] > 0 for r in group), med(r["hp"] for r in group),
              med(r["damage_taken"] for r in group), med(r["waves"][-1]["boss_sec"] for r in group if won(r)))
    print("满架首波", sorted(Counter(r["six_at"] for r in moving).items()))
    print("Ⅲ阶首波", sorted(Counter(r["first_iii"] for r in moving).items()))
    print("枪款  强化款  刷新费  余额  胜局击破",
          *(med(r["ledger"][k] for r in moving) for k in ("gun_cost", "mod_cost", "reroll_cost")),
          med(r["coins"] for r in moving), med(r["kills"] for r in moving if won(r)))
    print("强化覆盖局数", [sum(r["waves"][-1]["modules"][i] > 0 for r in moving) for i in range(12)])
    print("移动失利", [(r["seed"], r["start"], r["control"], r["wave"]) for r in moving if not won(r)])
    counts = [[sum(call[0] == phase for call in r["calls"]) for r in moving if won(r)] for phase in range(3)]
    require(all(min(c) >= 2 for c in counts), f"Boss phase skipped in {name}")
    print("胜局三阶段起手次数（最少、中位数、最多）", [(min(c), median(c), max(c)) for c in counts])
    print("波次  到达样本数  平均在场敌人  平均受击次数  精英击破秒数  Ⅲ阶枪数")
    for i in range(15):
        wave = [r["waves"][i] for r in moving if len(r["waves"]) > i]
        print(i + 1, len(wave), f'{mean(w["mean"] for w in wave):.2f}', f'{mean(w["hits"] for w in wave):.2f}',
              med(w["boss_sec"] for w in wave if w["boss_sec"] >= 0),
              med(sum(rank == 3 for _, rank in w["rack"]) for w in wave))


def fixed(name, key, ids):
    data = read(name)
    require(Counter((r["seed"], r[key]) for r in data) == Counter(product(SEEDS, ids))
            and all(r["valid"] for r in data), f"Missing or invalid trial in {name}")
    print(f"\n{name}  标价  胜局数  胜局用时  余血  近身命中  冻结命中  额外跳数  电弧每秒伤害")
    for i in ids:
        group = [r for r in data if r[key] == i]
        print(i, group[0].get("list_price", "—"), sum(map(won, group)),
              med(r["seconds"] for r in group if won(r)),
              *(med(r[k] for r in group) for k in ("hp", "close_packets", "frozen_packets", "extra_jumps")),
              med(r["damage"].get("arc", 0) / r["seconds"] for r in group))


def opening():
    data = read("opening")
    require(len(data) == 216 and len(set((r["seed"], r["start"], r["control"]) for r in data)) == 216,
            "Incomplete opening sample")
    print("\n首次补给  样本数  到店  可购同款  首枚电池秒数  到店余额  最低到店余额")
    for ctrl in ("pilot", "weave", "learn"):
        for start in range(3):
            rows = [r for r in data if r["control"] == ctrl and r["start"] == start]
            shop = [r for r in rows if r["shop"]]
            print(ctrl, start, len(rows), len(shop), sum(r["affordable"] for r in shop),
                  med(r["first"] for r in shop), med(r["coins"] for r in shop), min(r["coins"] for r in shop))


def casual():
    print("\n随手购买  通关  满架  获得Ⅲ  余血  未花电池  失利波次")
    for name in ("baseline-casual", "compact-final-casual", "final-casual", "space-compact", "space-wide"):
        rows = read(name)
        seed_range = range(60, 72) if name.startswith("space-") else range(6, 12)
        require(Counter((r["seed"], r["start"]) for r in rows) ==
                Counter(product([41037 + i * 1707 for i in seed_range], range(3))), "Invalid casual cases")
        for row in rows:
            money = row["ledger"]
            require(row["control"] == "weave" and money["locks"] == money["rerolls"] == 0 and
                    row["income"] == row["coins"] + money["gun_cost"] + money["mod_cost"],
                    "Unexpected transaction in casual run")
            require((won(row) and len(row["waves"]) == 15 and len(row["phases"]) == 3 and row["hp"] > 0)
                    or (row["outcome"] == "LOST" and row["hp"] == 0), "Invalid outcome in casual run")
        print(name, f"{sum(map(won, rows))}/{len(rows)}", sum(r["six_at"] > 0 for r in rows),
              sum(r["first_iii"] > 0 for r in rows), med(r["hp"] for r in rows), med(r["coins"] for r in rows),
              [r["wave"] for r in rows if not won(r)])


def spacing():
    print("\n枪架间距组别  同局均满架并通关  满架后平均受击  满架后平均每分钟受击  满架后最低余血中位数")
    require(read("space-prior") == read("compact-final-casual")[:3], "Original spacing was not reproduced")
    for names in [("compact-final", "final"), ("compact-final-casual", "final-casual"),
                  ("space-compact", "space-wide")]:
        copies = [{(r["seed"], r["start"], r["control"]): r for r in read(name)} for name in names]
        require(copies[0].keys() == copies[1].keys(), "Spacing cases differ")
        pairs = []
        for k, old in copies[0].items():
            new = copies[1][k]
            for a, b in zip(old["waves"], new["waves"]):
                if len(a["rack"]) >= 5:
                    break
                require(a == b, f"Unrelated change before five guns in {k}")
            if all(won(r) and r["six_at"] > 0 for r in (old, new)):
                pairs.append(k)
        for name, copy in zip(names, copies):
            waves = [copy[k]["waves"][copy[k]["six_at"] - 1:] for k in pairs]
            hits = [sum(w["hits"] for w in group) for group in waves]
            seconds = sum(w["seconds"] for group in waves for w in group)
            print(name, len(pairs), f"{mean(hits):.2f}", f"{60 * sum(hits) / seconds:.2f}",
                  med(min(w["hp_min"] for w in group) for group in waves))
        outcomes = paired_outcomes([(copies[0][k], copies[1][k]) for k in copies[0]])
        print("前后都赢 / 仅原间距赢 / 仅新间距赢 / 都输", outcomes)


def wing(prefix=""):
    data = read(prefix + "wing")
    extra = [41037 + 1707 * i for i in range(30, 60)]
    branches = ["none", "earlier", "release"]
    require(Counter((r["seed"], r["branch"]) for r in data) ==
            Counter(product(SEEDS + extra, branches)) and all(r["valid"] for r in data), "Wing study incomplete")
    by_id = {(r["seed"], r["branch"]): r for r in data}
    tests = [(prefix + "modules", "release", 9), (prefix + "modules", "none", -1)]
    if prefix == "compact-":
        tests.append(("modules-preview", "earlier", 9))
    for name, branch, mod in tests:
        for r in read(name):
            if r["module"] == mod:
                repeat = by_id[(r["seed"], branch)]
                require(all(repeat[k] == r[k] for k in ("hp", "damage", "seconds", "kills", "outcome")),
                        "Initial six cases differ from the isolated replication")
    print(f"\n{prefix}wing  导电翼额外 30 种子  胜局数  胜局用时  余血  电弧每秒伤害")
    for branch in branches:
        group = [by_id[(s, branch)] for s in extra]
        print(branch, sum(map(won, group)), med(r["seconds"] for r in group if won(r)),
              med(r["hp"] for r in group), med(r["damage"]["arc"] / r["seconds"] for r in group))
    pairs = [(by_id[(s, "earlier")], by_id[(s, "release")]) for s in extra]
    print("两版都赢 / 只旧版赢 / 只新版赢 / 都输", paired_outcomes(pairs))
    print("共同胜局新版减旧版秒数中位数", med(b["seconds"] - a["seconds"] for a, b in pairs if won(a) and won(b)))


def nearby():
    data = read("nearby")
    extra = [41037 + 1707 * i for i in range(30, 60)]
    require(Counter(r["seed"] for r in data) == Counter(SEEDS + extra)
            and all(r["valid"] and r["module"] == 11 for r in data), "Close-range study incomplete")
    base = {r["seed"]: r for r in read("wing") if r["branch"] == "none"}
    close = {r["seed"]: r for r in data}
    for original in read("modules"):
        if original["module"] == 11:
            check = {k: v for k, v in close[original["seed"]].items() if k != "branch"}
            require(original == check, "Cannot replicate initial close-range trial")
    pairs = [(base[s], close[s]) for s in extra]
    require(all(a["rack"] == b["rack"] and a["levels"][:11] == b["levels"][:11]
                and a["levels"][11] + 1 == b["levels"][11] for a, b in pairs), "Wrong close-range build")
    print("\n贴身增压额外 30 种子  胜局数  胜局用时  余血  近身命中")
    for label, table in (("不增配", base), ("贴身增压", close)):
        rows = [table[s] for s in extra]
        print(label, sum(map(won, rows)), med(r["seconds"] for r in rows if won(r)),
              med(r["hp"] for r in rows), med(r["close_packets"] for r in rows))
    print("都赢 / 仅未装备赢 / 仅装备赢 / 都输", paired_outcomes(pairs))
    print("共同胜局装备减未装备秒数中位数",
          med(b["seconds"] - a["seconds"] for a, b in pairs if won(a) and won(b)))


def probes():
    print("\n同站位分离  版本  敌人数  中位数微秒  P95微秒  位置指纹")
    fingerprints = {}
    for name in ("array-before", "array-after", "baseline-probe", "final-probe"):
        rows = [json.loads((ROOT / f"{name}-{i}.json").read_text(encoding="utf-8"))["rows"]
                for i in (1, 2, 3)]
        for group in zip(*rows):
            if "crowd" not in group[0]:
                require(group[0] == group[1] == group[2], "Unstable motion")
                if name.endswith("probe"):
                    print(name, group[0])
                continue
            n = group[0]["crowd"]
            signature = fingerprints.setdefault(n, group[0]["positions_hash"])
            require(all(r["positions_hash"] == signature and len(r["separation_us"]) == 300 for r in group),
                    "Positions or sample counts differ")
            print(name, n, med(median(r["separation_us"]) for r in group),
                  med(sorted(r["separation_us"])[284] for r in group), signature)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    for variant in ("baseline", "candidate", "compact-final", "final"):
        campaign(variant)
    opening()
    casual()
    spacing()
    fixed("modules-preview", "module", range(-1, 12))
    fixed("compact-modules", "module", range(-1, 12))
    fixed("modules", "module", range(-1, 12))
    wing("compact-")
    wing()
    nearby()
    fixed("extremes-preview", "preset", range(13))
    fixed("compact-extremes", "preset", range(13))
    fixed("extremes", "preset", range(13))
    probes()
