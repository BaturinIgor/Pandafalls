#!/usr/bin/env python3
"""Level generator for Panda Falls. Writes PandaFalls/Resources/levels.json.

Tile codes (row-major, top row first), rotation r = clockwise quarter turns from the art:
  s straight (art: L-R)   c corner (art: L-B)   t T (art: L-R-B)   x cross   e dead end (art: L)
  S water spring (fixed, wet, opens like 'e' rotated)   P pond goal   G garden goal   R rock (fixed, blocked)
  suffix '!' = fixed (cannot be turned).
Every level stores its intended solution rotations ("sol") so tests can prove it is solvable,
and "need" = turns the intended solution takes from the scrambled start. moves = need + slack.
"""
import json, random, os

DIRS = ['T', 'R', 'B', 'L']
D = {'T': (-1, 0), 'R': (0, 1), 'B': (1, 0), 'L': (0, -1)}
OPP = {'T': 'B', 'B': 'T', 'L': 'R', 'R': 'L'}
BASE = {'s': {'L', 'R'}, 'c': {'L', 'B'}, 't': {'L', 'R', 'B'}, 'x': {'L', 'R', 'T', 'B'}, 'e': {'L'}, 'S': {'L'}}

def rot(dirs, r):
    out = set(dirs)
    for _ in range(r % 4):
        out = {DIRS[(DIRS.index(d) + 1) % 4] for d in out}
    return out

def kind_for(dirs):
    """(kind, rotation) whose openings == dirs."""
    for k in ['e', 's', 'c', 't', 'x']:
        for r in range(4):
            if rot(BASE[k], r) == set(dirs):
                return k, r
    raise ValueError(dirs)

def valid_rots(k, r):
    """all rotations giving the same openings as (k, r)."""
    target = rot(BASE[k], r)
    return [q for q in range(4) if rot(BASE[k], q) == target]

def random_path(rng, w, h, start, goal, blocked):
    """random self-avoiding walk from start to goal (both cells), biased toward goal."""
    for _ in range(400):
        path = [start]; seen = {start}
        cur = start
        ok = False
        for _ in range(w * h * 2):
            if cur == goal:
                ok = True; break
            opts = []
            for d, (dy, dx) in D.items():
                n = (cur[0] + dy, cur[1] + dx)
                if 0 <= n[0] < h and 0 <= n[1] < w and n not in seen and (n not in blocked or n == goal):
                    dist = abs(n[0] - goal[0]) + abs(n[1] - goal[1])
                    opts.append((dist, rng.random(), n))
            if not opts:
                break
            opts.sort()
            n = opts[0][2] if rng.random() < 0.55 else rng.choice(opts)[2]
            path.append(n); seen.add(n); cur = n
        if ok:
            return path
    return None

def dir_between(a, b):
    for d, (dy, dx) in D.items():
        if (a[0] + dy, a[1] + dx) == b:
            return d

def openings(k, r):
    if k in 'PG':
        return set(DIRS)
    if k == 'R':
        return set()
    return rot(BASE[k], r)

def solved(grid, rots, w, h):
    src = [(y, x) for y in range(h) for x in range(w) if grid[y][x] == 'S']
    seen = set(src); q = list(src); hit = set()
    while q:
        c = q.pop()
        if grid[c[0]][c[1]] in 'PG':
            continue
        for d in openings(grid[c[0]][c[1]], rots[c[0]][c[1]]):
            n = (c[0] + D[d][0], c[1] + D[d][1])
            if not (0 <= n[0] < h and 0 <= n[1] < w) or n in seen:
                continue
            if OPP[d] in openings(grid[n[0]][n[1]], rots[n[0]][n[1]]):
                seen.add(n); q.append(n)
                if grid[n[0]][n[1]] in 'PG':
                    hit.add(n)
    goals = {(y, x) for y in range(h) for x in range(w) if grid[y][x] in 'PG'}
    return hit == goals

def make_level(idx, rng):
    # difficulty curve: size and goal count grow, saw-tooth every 10 levels
    tier = min(5, (idx - 1) // 10)
    saw = (idx - 1) % 10
    sizes = [(4, 5), (5, 6), (5, 7), (6, 7), (6, 8), (6, 8)]
    w, h = sizes[tier]
    if idx > 40:
        # after 40 the board shape changes every level so it never feels like the same grid
        w, h = [(6, 8), (5, 8), (6, 7), (7, 8), (6, 6), (5, 7), (7, 7), (6, 8), (5, 6), (7, 8)][idx % 10]
        if idx % 10 == 0: w, h = 7, 8
    if idx <= 2:
        w, h = 3, 4
    elif idx <= 5:
        w, h = 4, 5
    ngoals = 1 if idx <= 6 else (2 if idx <= 25 or saw < 4 else 3)
    if saw == 9 and idx > 10:
        ngoals = min(3, ngoals + 1)  # "boss" level
    for attempt in range(4000):
        cells = {}
        src = (0, rng.randrange(w))
        goals = []
        taken = {src}
        while len(goals) < ngoals:
            g = (rng.randrange(max(2, h // 2), h), rng.randrange(w))
            if g not in taken and all(abs(g[0] - o[0]) + abs(g[1] - o[1]) > 1 for o in goals + [src]):
                goals.append(g); taken.add(g)
        opens = {}
        def add(c, d):
            opens.setdefault(c, set()).add(d)
        blocked = set(goals) | {src}
        tree = {src}
        okall = True
        for g in goals:
            # connect goal to the nearest cell of the existing water tree
            starts = sorted(tree, key=lambda c: abs(c[0] - g[0]) + abs(c[1] - g[1]) + rng.random() * 3)
            p = None
            for s in starts[:4]:
                if s in goals:
                    continue
                p = random_path(rng, w, h, s, g, (blocked | tree) - {s})
                if p and len(p) >= 3:
                    break
            if not p:
                okall = False; break
            for a, b in zip(p, p[1:]):
                d = dir_between(a, b)
                add(a, d); add(b, OPP[d])
            tree |= set(p[:-1])
        if not okall:
            continue
        if len(opens.get(src, ())) != 1:
            continue
        # junction degree <= 4 always; tile cells on the tree
        grid = [[None] * w for _ in range(h)]
        sol = [[0] * w for _ in range(h)]
        for c in tree:
            if c == src:
                continue
            k, r = kind_for(opens[c])
            grid[c[0]][c[1]] = k; sol[c[0]][c[1]] = r
        sr = kind_for(opens[src])[1]
        grid[src[0]][src[1]] = 'S'; sol[src[0]][src[1]] = sr
        for i, g in enumerate(goals):
            grid[g[0]][g[1]] = 'P' if (i % 2 == 0 or idx < 12) else 'G'
        # fill the rest
        rocks = 0
        for y in range(h):
            for x in range(w):
                if grid[y][x] is None:
                    if idx > 15 and rng.random() < (0.06 if idx <= 40 else 0.1) and rocks < (2 if idx <= 40 else 4):
                        grid[y][x] = 'R'; rocks += 1
                    else:
                        grid[y][x] = rng.choice('ssccctte') if idx > 3 else rng.choice('sscc')
                        sol[y][x] = rng.randrange(4)
        # scramble
        start = [[0] * w for _ in range(h)]
        need = 0
        scrambled = 0
        fixed = set()
        for y in range(h):
            for x in range(w):
                k = grid[y][x]
                if k in 'SPGR':
                    start[y][x] = sol[y][x]; continue
                if (y, x) in tree and idx > 20 and rng.random() < 0.12:
                    start[y][x] = sol[y][x]; fixed.add((y, x)); continue
                r = rng.randrange(4)
                if idx <= 6 and (y, x) in tree and scrambled >= idx + 1:
                    r = sol[y][x]
                if (y, x) in tree and r not in valid_rots(k, sol[y][x]):
                    scrambled += 1
                start[y][x] = r
                if (y, x) in tree:
                    vr = valid_rots(k, sol[y][x])
                    need += min((v - r) % 4 for v in vr)
        if need < max(2, ngoals + 1):
            continue
        if need > min(26, 3 + idx * 0.7) or need < min(12, 2 + idx // 6):
            continue
        if solved(grid, start, w, h) or not solved(grid, sol, w, h):
            continue
        slack = 3 if idx <= 5 else (2 + need // 4 if saw < 7 else 1 + need // 6)
        if idx < 30: slack = max(slack, 3)
        moves = need + slack
        codes = []
        for y in range(h):
            row = []
            for x in range(w):
                k = grid[y][x]
                row.append(f"{k}{start[y][x]}{'!' if (y, x) in fixed else ''}")
            codes.append(row)
        return {"id": idx, "w": w, "h": h, "moves": moves, "need": need,
                "tiles": [" ".join(r) for r in codes],
                "sol": [" ".join(str(v) for v in r) for r in sol]}
    raise RuntimeError(f"level {idx} failed")

def main():
    rng = random.Random(20261216)
    levels = [make_level(i, rng) for i in range(1, 121)]
    out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "PandaFalls", "Resources", "levels.json")
    json.dump({"version": 1, "levels": levels}, open(out, "w"), ensure_ascii=False, indent=0)
    for l in levels[:12] + levels[-3:]:
        print(l["id"], l["w"], "x", l["h"], "moves", l["moves"], "need", l["need"])

if __name__ == "__main__":
    main()
