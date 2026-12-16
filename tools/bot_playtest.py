#!/usr/bin/env python3
"""Bot playtest over all levels: three skill levels play each level many times.
A bot turns path tiles toward the solution; mistakes = wasted turns on decoys or over-turning.
Writes reports/bot_playtest.md (win rates, hard spikes, too-easy runs, economy)."""
import json, random, statistics, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = json.load(open(os.path.join(ROOT, "PandaFalls/Resources/levels.json")))["levels"]
B = {'s': {3, 1}, 'L': {3, 1}, 'c': {3, 2}, 't': {3, 1, 2}, 'x': {0, 1, 2, 3}, 'e': {3}, 'S': {3}, 'P': {0, 1, 2, 3}, 'G': {0, 1, 2, 3}, 'R': set()}
D = [(-1, 0), (0, 1), (1, 0), (0, -1)]
ops = lambda k, r: frozenset((d + r) % 4 for d in B[k])

def parse(rows):
    out = []
    for r in rows:
        for c in r.split():
            out.append([c[0], int(''.join(ch for ch in c[1:] if ch.isdigit()) or 0), '!' in c])
    return out

def flow(t, w, h):
    q = [i for i, x in enumerate(t) if x[0] == 'S']; seen = set(q); wet = set(q); filled = set(); i = 0
    while i < len(q):
        c = q[i]; i += 1
        if t[c][0] in 'PG': continue
        for d in ops(t[c][0], t[c][1]):
            y, x = divmod(c, w); ny, nx = y + D[d][0], x + D[d][1]
            if not (0 <= ny < h and 0 <= nx < w): continue
            n = ny * w + nx
            if n in seen or (d + 2) % 4 not in ops(t[n][0], t[n][1]): continue
            seen.add(n)
            (filled if t[n][0] in 'PG' else wet).add(n)
            if t[n][0] not in 'PG': q.append(n)
    return wet, filled

SKILL = {"novice": (0.45, 0.35), "average": (0.25, 0.2), "strong": (0.1, 0.08)}  # (decoy-turn chance, overshoot chance)

def play(lv, skill, rng):
    w, h = lv['w'], lv['h']; t = parse(lv['tiles']); sol = [int(v) for r in lv['sol'] for v in r.split()]
    goals = {i for i, x in enumerate(t) if x[0] in 'PG'}
    st = [[k, sol[i] if (k in 'sctxe' and not f) else r, f] for i, (k, r, f) in enumerate(t)]
    path = [i for i in flow(st, w, h)[0] if t[i][0] in 'sctxe' and not t[i][2]]
    decoys = [i for i, x in enumerate(t) if x[0] in 'sctxe' and not x[2] and i not in path]
    moves = lv['moves']; pdec, pover = SKILL[skill]
    while moves > 0:
        if flow(t, w, h)[1] == goals: return True, moves
        wrong = [i for i in path if ops(t[i][0], t[i][1]) != ops(t[i][0], sol[i])]
        if not wrong: return True, moves
        if decoys and rng.random() < pdec:
            i = rng.choice(decoys)
        else:
            i = rng.choice(wrong)
            if rng.random() < pover and ops(t[i][0], (t[i][1] + 1) % 4) == ops(t[i][0], sol[i]):
                t[i][1] = (t[i][1] + 1) % 4; moves -= 1  # lands right but taps again by mistake
                if moves == 0: break
        t[i][1] = (t[i][1] + 1) % 4; moves -= 1
    return flow(t, w, h)[1] == goals, 0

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
    out = ["# Bot playtest (200 runs per level per skill)", "",
           "| lvl | size | moves | need | novice | average | strong | avg moves left (avg bot) |", "|---|---|---|---|---|---|---|---|"]
    for r in rows:
        out.append(f'| {r["id"]} | {r["size"]} | {r["moves"]} | {r["need"]} | {r["novice"]:.0%} | {r["average"]:.0%} | {r["strong"]:.0%} | {r["average_left"]:.1f} |')
    spikes = [r["id"] for r in rows if r["average"] < 0.35]
    easy = [r["id"] for r in rows if r["id"] > 10 and r["average"] > 0.97]
    out += ["", f"Average-player win rate overall: {statistics.mean(r['average'] for r in rows):.0%}",
            f"Hard spikes (average < 35%): {spikes}", f"Too easy after level 10 (average > 97%): {easy}",
            "", "Economy: 1 star per win, island = 22 stars (costs 1,2,2,3,3,3,4,4); 5 islands = 110 stars."]
    open(os.path.join(ROOT, "reports/bot_playtest.md"), "w").write("\n".join(out) + "\n")
    print("\n".join(out[-5:]))


def target(n):
    """Average-bot win-rate target: gentle start, then a saw-tooth (every 5th level harder, every 10th a boss)."""
    if n <= 5: return 0.95
    if n <= 15: return 0.85
    base = 0.72 if n <= 40 else 0.62
    if n % 10 == 0: return base - 0.25
    if n % 5 == 0: return base - 0.15
    if n % 5 == 1: return base + 0.12   # breather right after a hard one
    return base

def calibrate():
    """Sets each level's move budget so the average bot hits the target win rate."""
    path = os.path.join(ROOT, "PandaFalls/Resources/levels.json")
    data = json.load(open(path))
    for lv in data["levels"]:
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
    print("calibrated", len(data["levels"]))

if __name__ == "__main__" and os.environ.get("CALIBRATE"):
    calibrate(); main()

if __name__ == "__main__" and not os.environ.get("CALIBRATE"):
    main()
