#!/usr/bin/env python3
"""Levels MILL-200 (default 61-200) with the two late mechanics; 1..MILL-1 are kept as they are.
 mill  'M' (from 121): a fixed windmill open on every side. Water must reach it and it passes the
       water on, so the path has to go THROUGH the mill to the ponds behind it.
 honey 'H' hive spring + 'Q' honey pot (from 141): a second liquid. Honey pots need honey, ponds and
       gardens need water; where the two streams touch, the channel is spoiled (no win).
Then run: python3 tools/add_mechanics.py (ice/leak/fog/gate on top) and
          FROM=121 CALIBRATE=1 python3 tools/bot_playtest.py (move budgets from the bot)."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_levels import random_path, dir_between, kind_for, valid_rots, OPP
import bot_playtest as bot

# where the late mechanics start (round 9: earlier, so 48-120 are not a long stretch with nothing new)
MILL = int(os.environ.get("MILL", "61"))
HONEY = int(os.environ.get("HONEY", "91"))

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.join(ROOT, "PandaFalls/Resources/levels.json")
SHAPES = [(6, 8), (5, 8), (6, 7), (7, 8), (6, 6), (5, 7), (7, 7), (6, 8), (5, 6), (7, 8)]

def solved(grid, rots, w, h):
    t = [[grid[y][x], rots[y][x], False, 0, False] for y in range(h) for x in range(w)]
    _, filled, bad = bot.flow(t, w, h)
    goals = {y * w + x for y in range(h) for x in range(w) if grid[y][x] in bot.TARGETS}
    return filled == goals and not bad

def build_tree(rng, w, h, src, goals, blocked, via=None):
    """paths from src (through `via` first, if given) to every goal; returns (openings, tree) or None."""
    opens = {}
    def add(c, d): opens.setdefault(c, set()).add(d)
    tree = {src}
    order = ([via] if via else []) + goals
    for i, g in enumerate(order):
        if via and i > 0:
            starts = [via] + sorted(tree - {via}, key=lambda c: abs(c[0] - g[0]) + abs(c[1] - g[1]) + rng.random() * 3)
            starts = starts[:1] if rng.random() < 0.8 else starts[:3]   # mostly straight from the mill
        else:
            starts = sorted(tree, key=lambda c: abs(c[0] - g[0]) + abs(c[1] - g[1]) + rng.random() * 3)[:4]
        p = None
        for s in starts:
            if s in goals: continue
            p = random_path(rng, w, h, s, g, (blocked | tree) - {s})
            if p and len(p) >= 3: break
            p = None
        if not p: return None
        for a, b in zip(p, p[1:]):
            d = dir_between(a, b); add(a, d); add(b, OPP[d])
        tree |= set(p[:-1]) if g != via else set(p)
    return opens, tree

def make(idx, rng):
    w, h = SHAPES[idx % 10]
    if idx % 10 == 0: w, h = 7, 8
    mill = idx < HONEY or idx % 3 != 0        # mills only until honey arrives; later 2 of 3
    honey = idx >= HONEY and (idx % 2 == 1 or idx % 10 == 0)
    if idx in (HONEY, HONEY + 1): mill, honey = False, True   # honey is taught alone
    if idx in (MILL, MILL + 1): w, h = 5, 6   # the mill is taught on a small board
    if idx in (HONEY, HONEY + 1): w, h = 5, 6
    boss = idx % 10 == 0
    nw = 1 if idx < MILL + 4 else (2 if not boss else 3)
    if honey: nw = max(1, nw - 1)
    for attempt in range(6000):
        src = (0, rng.randrange(w))
        taken = {src}
        def pick(lo, hi):
            for _ in range(60):
                g = (rng.randrange(lo, hi), rng.randrange(w))
                if g not in taken and all(abs(g[0] - o[0]) + abs(g[1] - o[1]) > 1 for o in taken):
                    taken.add(g); return g
            return None
        m = pick(2, max(3, h // 2)) if mill else None
        if mill and not m: continue
        goals = [pick(max(2, h // 2), h) for _ in range(nw)]
        if None in goals: continue
        hive = pot = None
        if honey:
            hive = (h - 1, rng.randrange(w)) if rng.random() < 0.5 else (rng.randrange(h // 2, h), rng.choice([0, w - 1]))
            if hive in taken: continue
            taken.add(hive)
            pot = pick(0, h)
            if not pot: continue
        res = build_tree(rng, w, h, src, goals, set(taken) - {src}, via=m)
        if not res: continue
        opens, tree = res
        if len(opens.get(src, ())) != 1: continue
        grid = [[None] * w for _ in range(h)]; sol = [[0] * w for _ in range(h)]
        for c in tree:
            if c in (src, m): continue
            k, r = kind_for(opens[c]); grid[c[0]][c[1]] = k; sol[c[0]][c[1]] = r
        grid[src[0]][src[1]] = 'S'; sol[src[0]][src[1]] = kind_for(opens[src])[1]
        if m: grid[m[0]][m[1]] = 'M'
        for i, g in enumerate(goals): grid[g[0]][g[1]] = 'P' if (i % 2 == 0 or (mill and honey)) else 'G'   # max 3 goal kinds
        htree = set()
        if honey:
            # honey keeps a cell away from the water tree where it can (touching only through openings)
            hres = build_tree(rng, w, h, hive, [pot], (tree | set(goals) | {m} if m else tree | set(goals)) - {hive})
            if not hres: continue
            hopens, htree = hres
            if len(hopens.get(hive, ())) != 1: continue
            for c in htree:
                if c == hive: continue
                k, r = kind_for(hopens[c]); grid[c[0]][c[1]] = k; sol[c[0]][c[1]] = r
            grid[hive[0]][hive[1]] = 'H'; sol[hive[0]][hive[1]] = kind_for(hopens[hive])[1]
            grid[pot[0]][pot[1]] = 'Q'
        rocks = 0
        for y in range(h):
            for x in range(w):
                if grid[y][x] is None:
                    if rng.random() < 0.1 and rocks < 4:
                        grid[y][x] = 'R'; rocks += 1
                    else:
                        grid[y][x] = rng.choice('ssccctte'); sol[y][x] = rng.randrange(4)
        path = tree | htree
        if not solved(grid, sol, w, h):
            # decoys next to the mill/streams may carry liquid into the wrong place: re-roll them away
            fixed_ok = False
            for _ in range(40):
                t = [[grid[y][x], sol[y][x], False, 0, False] for y in range(h) for x in range(w)]
                wet, _, bad = bot.flow(t, w, h)
                stray = [divmod(i, w) for i in wet if divmod(i, w) not in path and grid[divmod(i, w)[0]][divmod(i, w)[1]] in 'sctxe']
                if not stray and solved(grid, sol, w, h): fixed_ok = True; break
                for (y, x) in stray: sol[y][x] = rng.randrange(4)
            if not fixed_ok: continue
        start = [[0] * w for _ in range(h)]; need = 0; fixed = set()
        for y in range(h):
            for x in range(w):
                k = grid[y][x]
                if k in 'SPGRMHQ': start[y][x] = sol[y][x]; continue
                if (y, x) in path and rng.random() < 0.1: start[y][x] = sol[y][x]; fixed.add((y, x)); continue
                r = rng.randrange(4); start[y][x] = r
                if (y, x) in path:
                    need += min((v - r) % 4 for v in valid_rots(k, sol[y][x]))
        intro = idx in (MILL, MILL + 1, HONEY, HONEY + 1)
        lo = 6 if intro else 14
        if need < lo or need > (10 if intro else 30): continue
        if solved(grid, start, w, h): continue
        codes = [" ".join(f"{grid[y][x]}{start[y][x]}{'!' if (y, x) in fixed else ''}" for x in range(w)) for y in range(h)]
        mech = (["mill"] if mill else []) + (["honey"] if honey else [])
        return {"id": idx, "w": w, "h": h, "moves": need + 4, "need": need, "tiles": codes,
                "sol": [" ".join(str(v) for v in sol[y]) for y in range(h)], "mech2": mech}
    raise RuntimeError(f"level {idx} failed")

def main():
    data = json.load(open(P))
    data["levels"] = [lv for lv in data["levels"] if lv["id"] < MILL]
    rng = random.Random(20261217)
    for i in range(MILL, 201):
        data["levels"].append(make(i, rng))
    json.dump(data, open(P, "w"), ensure_ascii=False, indent=1)
    print("levels", len(data["levels"]))

if __name__ == "__main__":
    main()
