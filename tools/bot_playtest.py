#!/usr/bin/env python3
"""Bot playtest over all levels: three skill levels play each level many times.
A bot turns path tiles toward the solution; mistakes = wasted turns on decoys or over-turning.
Writes reports/bot_playtest.md (win rates, hard spikes, too-easy runs, economy)."""
import json, random, statistics, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = json.load(open(os.path.join(ROOT, "PandaFalls/Resources/levels.json")))["levels"]
INTRO = set()
B = {'s': {3, 1}, 'L': {3, 1}, 'g': set(), 'h': {3, 1}, 'c': {3, 2}, 't': {3, 1, 2}, 'x': {0, 1, 2, 3}, 'e': {3}, 'S': {3}, 'P': {0, 1, 2, 3}, 'G': {0, 1, 2, 3}, 'R': set(),
     'M': {0, 1, 2, 3}, 'H': {3}, 'Q': {0, 1, 2, 3}}
GOALS = 'PGQ'          # liquid stops here
TARGETS = 'PGQM'       # must be reached (mill passes water on)
D = [(-1, 0), (0, 1), (1, 0), (0, -1)]
ops = lambda k, r: frozenset((d + r) % 4 for d in B[k])

def parse(rows):
    """[kind, rot, fixed, ice, fog] per cell."""
    out = []
    for r in rows:
        for c in r.split():
            out.append([c[0], int(''.join(ch for ch in c[1:] if ch.isdigit()) or 0), '!' in c, c.count('*'), '?' in c])
    return out

def spread(t, w, h, src):
    q = list(src); seen = set(q); wet = set(q); reached = set(); leak = set(); i = 0
    while i < len(q):
        c = q[i]; i += 1
        if t[c][0] in GOALS: continue
        for d in ops(t[c][0], t[c][1]):
            y, x = divmod(c, w); ny, nx = y + D[d][0], x + D[d][1]
            if not (0 <= ny < h and 0 <= nx < w): continue
            n = ny * w + nx
            if n in seen or (d + 2) % 4 not in ops(t[n][0], t[n][1]): continue
            seen.add(n)
            k = t[n][0]
            if k in GOALS: reached.add(n)
            elif k == 'M': reached.add(n); wet.add(n); q.append(n)
            elif k == 'L': wet.add(n); leak.add(n)
            elif k in 'SH': continue
            else: wet.add(n); q.append(n)
    return wet, reached, leak

def flow(t, w, h):
    """wet, filled (right liquid only), bad (leaks, mixed cells, spoiled goals)."""
    ww, wr, wl = spread(t, w, h, [i for i, x in enumerate(t) if x[0] == 'S'])
    hw, hr, hl = spread(t, w, h, [i for i, x in enumerate(t) if x[0] == 'H'])
    filled = set(); bad = set(wl | hl | (ww & hw))
    for c in wr | hr:
        good = (c in hr and c not in wr) if t[c][0] == 'Q' else (c in wr and c not in hr)
        (filled if good else bad).add(c)
    return ww | hw, filled, bad

SKILL = {"novice": (0.45, 0.35), "average": (0.25, 0.2), "strong": (0.1, 0.08)}  # (decoy-turn chance, overshoot chance)

def play(lv, skill, rng):
    w, h = lv['w'], lv['h']; t = parse(lv['tiles']); sol = [int(v) for r in lv['sol'] for v in r.split()]
    TURN = 'sctxeLgh'
    goals = {i for i, x in enumerate(t) if x[0] in TARGETS}
    st = [['h' if x[0] == 'g' else x[0], sol[i] if (x[0] in TURN and not x[2]) else x[1], x[2], 0, False] for i, x in enumerate(t)]
    path = [i for i in flow(st, w, h)[0] if t[i][0] in TURN and not t[i][2]] + [i for i, x in enumerate(t) if x[0] == 'L' and not x[2]]
    decoys = [i for i, x in enumerate(t) if x[0] in TURN and not x[2] and i not in path]
    moves = lv['moves']; pdec, pover = SKILL[skill]
    right = lambda i: t[i][0] == 'h' if t[i][0] in 'gh' else ops(t[i][0], t[i][1]) == ops(t[i][0], sol[i])
    def won():
        _, f, lk = flow(t, w, h); return f == goals and not lk
    def tap(i):
        nonlocal moves
        if t[i][4]: t[i][4] = False; return          # fog: first tap reveals, free
        moves -= 1
        if t[i][3] > 0: t[i][3] -= 1; return         # ice layer breaks
        if t[i][0] in 'gh': t[i][0] = 'h' if t[i][0] == 'g' else 'g'; return   # gate opens/closes
        t[i][1] = (t[i][1] + 1) % 4
    guard = 0
    while moves > 0 and guard < 2000:
        guard += 1
        if won(): return True, moves
        # the player can't judge a fogged tile: it reveals fogged path tiles first
        wrong = [i for i in path if t[i][4] or not right(i)]
        if not wrong: return won(), moves
        if decoys and rng.random() < pdec:
            i = rng.choice(decoys)
        else:
            i = rng.choice(wrong)
            if t[i][0] not in 'gh' and not t[i][4] and t[i][3] == 0 and rng.random() < pover and ops(t[i][0], (t[i][1] + 1) % 4) == ops(t[i][0], sol[i]):
                tap(i)                                   # lands right but taps again by mistake
                if moves == 0: break
        tap(i)
    return won(), moves

def main():
    rng = random.Random(7); N = 200
    rows = []
    for lv in L:
        r = {"id": lv["id"], "size": f'{lv["w"]}x{lv["h"]}', "moves": lv["moves"], "need": lv["need"]}
        for s in SKILL:
            res = [play(lv, s, rng) for _ in range(N)]
            r[s] = sum(1 for ok, _ in res if ok) / N
            r[s + "_left"] = statistics.mean(m for ok, m in res if ok) if any(ok for ok, _ in res) else 0
        rows.append(r)
    import hashlib
    digest = hashlib.sha1(open(os.path.join(ROOT, "PandaFalls/Resources/levels.json"), "rb").read()).hexdigest()[:12]
    out = ["# Bot playtest (200 runs per level per skill)", "", f"levels.json sha1: {digest}", "",
           "| lvl | size | moves | need | novice | average | strong | avg moves left (avg bot) |", "|---|---|---|---|---|---|---|---|"]
    for r in rows:
        out.append(f'| {r["id"]} | {r["size"]} | {r["moves"]} | {r["need"]} | {r["novice"]:.0%} | {r["average"]:.0%} | {r["strong"]:.0%} | {r["average_left"]:.1f} |')
    spikes = [r["id"] for r in rows if r["average"] < 0.35]
    easy = [r["id"] for r in rows if r["id"] > 10 and r["average"] > 0.97]
    out += ["", f"Average-player win rate overall: {statistics.mean(r['average'] for r in rows):.0%}",
            f"Hard spikes (average < 35%): {spikes}", f"Too easy after level 10 (average > 97%): {easy}",
            "", "Economy: 1-3 stars per win (by slack left), island = 51 stars (costs 2,4,5,6,7,8,9,10); 5 islands = 255 stars, then a star chest every 30 stars."]
    open(os.path.join(ROOT, "reports/bot_playtest.md"), "w").write("\n".join(out) + "\n")
    print("\n".join(out[-5:]))


def intro_levels():
    """the first two levels of every mechanic (they teach, they don't test)"""
    first = {}
    for lv in sorted(L, key=lambda l: l["id"]):
        for m in lv.get("mech", []):
            first.setdefault(m, lv["id"])
    return {i for f in first.values() for i in (f, f + 1)}

def target(n):
    """Average-bot win-rate target: gentle start, then a saw-tooth (every 5th level harder, every 10th a boss)."""
    if n <= 5: return 0.95
    if n <= 15: return 0.85
    if n in INTRO: return 0.88
    base = 0.80 if n <= 30 else (0.72 if n <= 60 else 0.70)
    if n % 10 == 0: return base - 0.15   # bosses: hard but fair (~55% for the average player)
    if n % 5 == 0: return base - 0.10
    if n % 5 == 1: return base + 0.12   # breather right after a hard one
    return base

def calibrate():
    """Sets each level's move budget so the average bot hits the target win rate."""
    path = os.path.join(ROOT, "PandaFalls/Resources/levels.json")
    data = json.load(open(path))
    first = int(os.environ.get("FROM", "1"))
    last = int(os.environ.get("TO", "100000"))
    global L, INTRO
    L = data["levels"]; INTRO = intro_levels()
    for lv in data["levels"]:
        if lv["id"] < first or lv["id"] > last: continue
        rng = random.Random(lv["id"])
        want = target(lv["id"])
        lo, hi = lv["need"], lv["need"] * 3 + 10
        while lo < hi:
            mid = (lo + hi) // 2
            trial = dict(lv, moves=mid)
            rate = sum(play(trial, "average", rng)[0] for _ in range(300)) / 300
            if rate >= want: hi = mid
            else: lo = mid + 1
        lv["moves"] = max(lo, lv["need"] + 2)
    json.dump(data, open(path, "w"), separators=(",", ":"))
    L = data["levels"]   # the report must show the levels as they are now
    print("calibrated", len(data["levels"]))

if __name__ == "__main__" and os.environ.get("CALIBRATE"):
    calibrate(); main()

if __name__ == "__main__" and not os.environ.get("CALIBRATE"):
    main()
