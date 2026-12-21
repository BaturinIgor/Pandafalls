#!/usr/bin/env python3
"""Late levels. By default (FROM=201) this script writes levels 201-300 and the two clean intro levels
of the counting tile (121, 122); every other level in the file stays exactly as it is.
FROM=61 is the old run that made 61-200 (kept for reference: it reproduces their base layouts).

201-300 (round 17, A14):
 - need_target(n) = 18 + n / 10, capped by what the board allows: the path may take a growing share
   of the board (NEED_SHARE: 0.68 of the cells at 201, 0.76 at 300), so `need` grows from ~30 to ~34;
 - decoy density grows slowly: fewer rocks among the cells off the path (8 % at 201, 4 % at 300);
 - the ten board sizes come in a new shuffled order every 30 levels (bosses stay 7x8, the largest board);
 - mill / honey themes as before, old modifiers and counting tiles come from add_mechanics.py.

Levels MILL-200 (default 61-200) with the two late mechanics; 1..MILL-1 are kept as they are.
 mill  'M' (from 121): a fixed windmill open on every side. Water must reach it and it passes the
       water on, so the path has to go THROUGH the mill to the ponds behind it.
 honey 'H' hive spring + 'Q' honey pot (from 141): a second liquid. Honey pots need honey, ponds and
       gardens need water; where the two streams touch, the channel is spoiled (no win).
Then run: python3 tools/add_mechanics.py (ice/leak/fog/gate/count on top),
          FROM=121 CALIBRATE=1 python3 tools/bot_playtest.py (move budgets from the average bot) and
          python3 tools/check_levels.py (every rule the Swift tests check, for all levels)."""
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

def need_target(n):
    return 18 + n / 10

def need_share(n):
    """how much of the board the taps may add up to (the cap of need_target): 0.68 at 201, 0.76 at 300"""
    return 0.68 + 0.08 * min(1.0, max(0.0, (n - 200) / 100))

def late_shape(idx):
    """201+: the nine non-boss sizes in an order that is shuffled anew every 30 levels; every 10th is 7x8"""
    if idx % 10 == 0: return 7, 8
    order = SHAPES[:9]
    random.Random(3000 + (idx - 201) // 30).shuffle(order)
    return order[idx % 10 - 1]

def legacy_spec(idx):
    """what the generator did for 61-200"""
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
    intro = idx in (MILL, MILL + 1, HONEY, HONEY + 1)
    return {"w": w, "h": h, "mill": mill, "honey": honey, "nw": nw, "need": (6, 10) if intro else (14, 30),
            "rock_p": 0.1, "rocks": 4, "fix_p": 0.1, "walk": random_path}

def winding_path(greedy):
    """gen_levels.random_path with its own pull toward the goal (0.55 there): less pull, longer ways"""
    def walk(rng, w, h, start, goal, blocked):
        for _ in range(400):
            path = [start]; seen = {start}; cur = start; ok = False
            for _ in range(w * h * 2):
                if cur == goal: ok = True; break
                opts = []
                for dy, dx in ((-1, 0), (0, 1), (1, 0), (0, -1)):
                    n = (cur[0] + dy, cur[1] + dx)
                    if 0 <= n[0] < h and 0 <= n[1] < w and n not in seen and (n not in blocked or n == goal):
                        opts.append((abs(n[0] - goal[0]) + abs(n[1] - goal[1]), rng.random(), n))
                if not opts: break
                opts.sort()
                n = opts[0][2] if rng.random() < greedy else rng.choice(opts)[2]
                path.append(n); seen.add(n); cur = n
            if ok: return path
        return None
    return walk

def late_spec(idx, relax=0):
    """201-300"""
    import add_mechanics
    w, h = late_shape(idx)
    boss = idx % 10 == 0
    mill = idx % 3 != 0
    honey = idx % 2 == 1 or boss
    nw = (4 if boss else 3) if w * h >= 42 else 2
    if honey: nw -= 1
    ok = add_mechanics.modifiers(idx, MILL, HONEY)
    extra = (5 if ok["ice"] else 0) + (5 if ok["leak"] else 0) + (1 if ok["gate"] else 0)   # taps the modifiers add to `need`
    t = min(need_target(idx), need_share(idx) * w * h) - extra
    grow = (idx - 200) / 100
    return {"w": w, "h": h, "mill": mill, "honey": honey, "nw": nw, "need": (round(t) - 2 - relax, round(t) + 2),
            "rock_p": 0.08 - 0.04 * grow, "rocks": 3, "fix_p": 0.08, "walk": winding_path(0.45 - 0.1 * (relax > 0))}

def count_intro_spec(idx):
    """121, 122: the counting tile is taught alone on a small plain board (one pond, then pond + garden)"""
    return {"w": 5, "h": 6, "mill": False, "honey": False, "nw": 1 if idx == COUNT else 2, "need": (6, 10),
            "rock_p": 0.1, "rocks": 4, "fix_p": 0.1, "walk": random_path}

def build_tree(rng, w, h, src, goals, blocked, via=None, walk=random_path):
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
            p = walk(rng, w, h, s, g, (blocked | tree) - {s})
            if p and len(p) >= 3: break
            p = None
        if not p: return None
        for a, b in zip(p, p[1:]):
            d = dir_between(a, b); add(a, d); add(b, OPP[d])
        tree |= set(p[:-1]) if g != via else set(p)
    return opens, tree

def make(idx, rng, spec=None, tries=6000):
    spec = spec or legacy_spec(idx)
    w, h, mill, honey, nw = spec["w"], spec["h"], spec["mill"], spec["honey"], spec["nw"]
    for attempt in range(tries):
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
        res = build_tree(rng, w, h, src, goals, set(taken) - {src}, via=m, walk=spec["walk"])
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
            hres = build_tree(rng, w, h, hive, [pot], (tree | set(goals) | {m} if m else tree | set(goals)) - {hive}, walk=spec["walk"])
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
                    if rng.random() < spec["rock_p"] and rocks < spec["rocks"]:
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
                if (y, x) in path and rng.random() < spec["fix_p"]: start[y][x] = sol[y][x]; fixed.add((y, x)); continue
                r = rng.randrange(4); start[y][x] = r
                if (y, x) in path:
                    need += min((v - r) % 4 for v in valid_rots(k, sol[y][x]))
        if need < spec["need"][0] or need > spec["need"][1]: continue
        if solved(grid, start, w, h): continue
        if spec.get("accept") and not spec["accept"](grid, start, sol, path): continue
        codes = [" ".join(f"{grid[y][x]}{start[y][x]}{'!' if (y, x) in fixed else ''}" for x in range(w)) for y in range(h)]
        mech = (["mill"] if mill else []) + (["honey"] if honey else [])
        return {"id": idx, "w": w, "h": h, "moves": need + 4, "need": need, "tiles": codes,
                "sol": [" ".join(str(v) for v in sol[y]) for y in range(h)], "mech2": mech}
    if spec.get("soft"): return None
    raise RuntimeError(f"level {idx} failed")

COUNT = 121
FROM = int(os.environ.get("FROM", "201"))
LAST = int(os.environ.get("LAST", "300"))

def make_late(idx):
    """a level of 201-300: its own seed; if the board can't carry the wanted need, the lower bound gives way"""
    for relax in (0, 2, 4, 6, 9, 12):
        spec = late_spec(idx, relax); spec["soft"] = True
        lv = make(idx, random.Random(20261221 * 1000 + idx * 10 + (relax > 0)), spec, tries=3000)
        if lv: return lv, relax
    raise RuntimeError(f"level {idx} failed")

def make_count_intro(idx):
    """a path corner or tee that needs exactly 1 turn (121) / 2 turns (122) must exist: it becomes the counting tile"""
    want = 1 if idx == COUNT else 2
    def accept(grid, start, sol, path):
        return any(grid[y][x] in 'ct' and (sol[y][x] - start[y][x]) % 4 == want for (y, x) in path if grid[y][x] in 'ct')
    spec = count_intro_spec(idx); spec["accept"] = accept
    return make(idx, random.Random(20261221 * 1000 + idx), spec)

def main():
    data = json.load(open(P))
    if FROM <= 200:
        # the old run: 61-200 from one seed (base layouts only; marks and budgets come from the other scripts)
        data["levels"] = [lv for lv in data["levels"] if lv["id"] < MILL]
        rng = random.Random(20261217)
        for i in range(MILL, 201):
            data["levels"].append(make(i, rng))
    else:
        old = {lv["id"]: lv for lv in data["levels"]}
        out = []; relaxed = []
        for i in range(1, LAST + 1):
            if i in (COUNT, COUNT + 1):
                lv = make_count_intro(i)
                # an unchanged layout keeps its marks and its calibrated budget
                out.append(old[i] if i in old and old[i].get("base_tiles") == lv["tiles"] else lv)
            elif i < FROM:
                out.append(old[i])
            else:
                lv, relax = make_late(i)
                if relax: relaxed.append((i, f'{lv["w"]}x{lv["h"]}', relax))
                out.append(old[i] if i in old and old[i].get("base_tiles") == lv["tiles"] else lv)
        data["levels"] = out
        if relaxed: print("need window widened downward (level, board, by):", relaxed)
    bot.save(data)
    print("levels", len(data["levels"]))

if __name__ == "__main__":
    main()
