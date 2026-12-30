"""Stationary, instant-hit pressure probe. Run with Python 3.12, no packages."""

from collections import Counter
from dataclasses import dataclass
from math import cos, hypot, sin, tau
from random import Random

HZ, SECONDS = 30, 12
SPAWN, REACH, DANGER, CONTACT = 11.0, 9.0, 3.0, 0.9
COUNTS = (15, 60, 144)
SEEDS = range(201, 233)
# Cooldown (ticks), damage by hit index. All primaries deliver 36 HP/s.
GUNS = {"K": (5, [6]), "P": (30, [36] * 4), "L": (15, [18, 12, 8])}


@dataclass(eq=False)
class Enemy:
    tick: int
    dx: float
    dz: float
    hp: int
    speed: float
    r: float = SPAWN

    def advance(self, tick):
        # Birth counts as step one. Repeated subtraction drifts at exact boundaries.
        self.r = SPAWN - (tick - self.tick + 1) * self.speed / HZ

    def distance(self, other):
        return hypot(self.dx * self.r - other.dx * other.r, self.dz * self.r - other.dz * other.r)


def check_boundaries():
    # Expected first step inside each closed radius, including the heavy at 9 and 3 m.
    for speed, expected in ((1.7, [36, 142, 179]), (3.1, [20, 78, 98]), (1.25, [48, 192, 243])):
        e = Enemy(17, 1, 0, 1, speed)
        crossed = []
        for step in range(1, expected[-1] + 1):
            before = e.r
            e.advance(e.tick + step - 1)
            crossed.extend(step for edge in (REACH, DANGER, CONTACT) if e.r <= edge < before)
        assert crossed == expected, (speed, crossed, expected)


def schedule(seed, n, grouped):
    rng = Random(seed * 1000 + n)
    for i in range(n):
        if i % 4 == 0:
            axis = rng.random() * tau
        jitter = rng.random() - 0.5
        angle = axis + jitter * (0.20 if grouped else tau)
        roll = rng.random()
        hp, speed = (30, 1.7) if roll < 0.6 else (16, 3.1) if roll < 0.85 else (84, 1.25)
        yield Enemy(i * HZ * SECONDS // n, cos(angle), sin(angle), hp, speed)


def victims(gun, target, visible):
    if gun == "K":
        return [target]
    if gun == "P":
        # Intersect a finite beam with the visible centers, front to back.
        ray = []
        for e in visible:
            depth = e.r * (target.dx * e.dx + target.dz * e.dz)
            offset = e.r * abs(target.dx * e.dz - target.dz * e.dx)
            if depth > 0 and offset <= 0.55:
                ray.append((depth, e))
        return [e for _, e in sorted(ray, key=lambda pair: pair[0])[:4]]
    hits = [target]
    while len(hits) < 3:
        last = hits[-1]
        other = min((e for e in visible if e not in hits), key=last.distance, default=None)
        if other is None or last.distance(other) > 2.3:
            break
        hits.append(other)
    return hits


def simulate(seed, n, loadout, aim, grouped):
    due = list(schedule(seed, n, grouped))[::-1]
    live, ready = [], [0] * len(loadout)
    stats = Counter()
    priority = (lambda e: e.r) if aim == "near" else (lambda e: (e.r - CONTACT) / e.speed)
    for tick in range(HZ * (SECONDS + 10)):
        while due and due[-1].tick == tick:
            live.append(due.pop())
        for e in live:
            old = e.r
            e.advance(tick)
            if e.r <= DANGER < old:
                stats["danger"] += 1
            if e.r <= CONTACT:
                stats["contact"] += 1
        live = [e for e in live if e.r > CONTACT]
        visible = [e for e in live if e.r <= REACH]
        for slot, gun in enumerate(loadout):
            if not visible:
                break
            if tick < ready[slot]:
                continue
            target = min(visible, key=priority)
            hits = victims(gun, target, visible)
            cooldown, damages = GUNS[gun]
            ready[slot] = tick + cooldown
            stats[gun] += 1
            stats[gun + "+"] += int(len(hits) > 1)
            for e, amount in zip(hits, damages):
                e.hp -= amount
                if e.hp <= 0:
                    stats["killed"] += 1
                    live.remove(e)
                    visible.remove(e)
        if not live and not due:
            break
    assert stats["killed"] + stats["contact"] == n
    assert stats["contact"] <= stats["danger"] <= n
    return stats


def summarize(loadout, aim="near", grouped=True):
    cells = []
    for n in COUNTS:
        total = Counter()
        for seed in SEEDS:
            trial = simulate(seed, n, loadout, aim, grouped)
            total.update(trial)
            total["touched"] += int(trial["contact"] > 0)
        pressure = "/".join(f"{100 * total[k] / (n * len(SEEDS)):.1f}"
                            for k in ("danger", "contact"))
        multi = "/".join(f"{100 * total[g + '+'] / total[g]:.1f}" if total[g] else "-"
                         for g in "PL")
        cells.append(f"{n:3}: {pressure} ({multi}) [{total['contact']},{total['touched']}]")
    print(f"{loadout:6} {aim:4} {'group' if grouped else 'spread'}", *cells, sep="\t")


if __name__ == "__main__":
    check_boundaries()
    print("loadout aim  spawn\tN: danger%/contact% (multi-hit P%/L%) [contacts,seeds touched]")
    for loadout in ("K", "KKK", "PPP", "LLL", "KPL", "KPLKPL"):
        summarize(loadout)
    summarize("K", aim="eta")
    for loadout in ("KPL", "KPLKPL"):
        summarize(loadout, aim="eta")
        summarize(loadout, grouped=False)
    summarize("LPK")
