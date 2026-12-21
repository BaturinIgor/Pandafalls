#!/usr/bin/env python3
"""Adds the mechanics to levels.json (idempotent: it rebuilds the marks from base_tiles).
 ice   (from 16): '*' layers on path tiles that need turning; each layer costs one tap.
 leak  (from 26): a decoy straight becomes 'L' and starts pointed into the water: turn it away.
 fog   (from 36): '?' hides tiles until water flows next to them.
 gate  (from 46): a path straight becomes a closed sluice gate, a tap opens it.
 count (from 121): "^N" on path tiles (s, c, t) that need k >= 1 turns: the tile turns only N more
       times. N = k + 1 (one spare turn: one turn too many and it is jammed) or N = k (exact: it
       locks in the right position). Never under ice or fog, never a gate or a leak. See count_plan().
Moves grow by the extra taps needed (+2 with fog); counting tiles add no taps, so no moves.
Levels 1..KEEP (120) are live and are NOT rebuilt: they stay byte for byte as they are in the file.
A rebuilt level keeps its move budget when its tiles come out the same (so a second run changes
nothing); a changed level gets base + extra and waits for the bot (CALIBRATE=1 tools/bot_playtest.py)."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.join(ROOT, "PandaFalls/Resources/levels.json")
B = {'s': {3, 1}, 'L': {3, 1}, 'g': set(), 'h': {3, 1}, 'c': {3, 2}, 't': {3, 1, 2}, 'x': {0, 1, 2, 3}, 'e': {3}, 'S': {3},
     'P': {0, 1, 2, 3}, 'G': {0, 1, 2, 3}, 'R': set(), 'M': {0, 1, 2, 3}, 'H': {3}, 'Q': {0, 1, 2, 3}}
D = [(-1, 0), (0, 1), (1, 0), (0, -1)]
ops = lambda k, r: frozenset((d + r) % 4 for d in B[k])

def flow(k, r, w, h):
    """wet, filled, bad — same rules as the game (two liquids, mills), shared with the bot."""
    import bot_playtest as bot
    return bot.flow([[k[i], r[i], False, 0, False] for i in range(len(k))], w, h)

KEEP = int(os.environ.get("KEEP", "120"))     # levels 1..KEEP are not touched at all
COUNT = int(os.environ.get("COUNT", "121"))   # the counting tile arrives here
# Round 17 point calibrations of live levels (absolute budgets, measured with 3000 average-bot runs):
#  20: 29 -> 26 (boss, target 65 %: 83 % -> 71 %)      107: 54 -> 51 (target 70 %: 83 % -> 74 %)
# Asked for but NOT supported by the numbers, so left alone: 50 (55 % at a 57 % target; the 50 % in the old
# report was 200-run noise) and the 6x6 boards (none under 55 %; the lowest is 74 with 65 %).
POINT_MOVES = {20: 26, 107: 51}
FALSE_JAM_RUNS = 30                           # searcher runs per round that look for false jams
FORGIVING = {124: 2, 125: 3, 128: 2, 132: 2, 134: 2, 137: 2, 140: 3}   # 123-140: ~40 % of levels (7 of 18), never a breather

def count_plan(n):
    """(tiles with one spare turn, tiles with exactly the turns they need) on level n.
    The average bot over-turns a tile with a spare turn 1 time in 10, so the win rate can't pass 0.9 ** spare:
    breathers (target 82 %) carry one such tile, normal levels (70 %) two, hard ones and bosses (60 / 55 %) three."""
    if n < COUNT: return 0, 0
    if n in (COUNT, COUNT + 1): return 1, 0            # the intro: one tile, one spare turn
    rng = random.Random(7000 + n)
    boss, hard, breather = n % 10 == 0, n % 5 == 0, n % 5 == 1
    if n <= 140: return FORGIVING.get(n, 0), 0         # forgiving: every tile has a spare turn
    if n <= 200:                                       # 2-4 tiles, about half exact; bosses 4-5
        if boss: return rng.choice([(2, 2), (3, 2)])
        if breather: return 1, 1
        if hard: return rng.choice([(2, 1), (2, 2)])
        return rng.choice([(1, 1), (2, 1), (1, 2), (2, 2)])
    late = n > 250                                     # 201-300: the main tool, 3-5 tiles, bosses 5-6
    if boss: return (3, 3) if late else (3, 2)
    if breather: return (1, 3) if late else (1, 2)
    if hard: return (3, 2) if late else rng.choice([(3, 1), (2, 2)])
    return rng.choice([(2, 2), (2, 3)]) if late else rng.choice([(2, 1), (2, 2)])

def modifiers(n, start=61, honey_at=91):
    """which of the old modifiers level n carries"""
    ok = {"ice": n >= 16 and (n < 26 or n % 3 != 2), "leak": n >= 26 and (n < 36 or n % 3 != 0),
          "fog": n >= 36 and (n < 46 or n % 4 == 1), "gate": n >= 46 and n % 5 != 1}
    if n in (start, start + 1, honey_at, honey_at + 1, COUNT, COUNT + 1):   # a new mechanic is taught alone
        ok = {m: False for m in ok}
    elif n >= start:
        # late levels: at most two of the old modifiers on top of the mill / honey
        on = [m for m in ok if ok[m]]
        cap = 1 if (start + 2 <= n < start + 6 or honey_at + 2 <= n < honey_at + 6) else 2   # ease in after an intro
        keep2 = set(random.Random(5000 + n).sample(on, min(cap, len(on))))
        ok = {m: m in keep2 for m in ok}
    return ok

def main():
    data = json.load(open(P)); L = data["levels"]
    start = int(os.environ.get("MILL", "61"))
    honey_at = int(os.environ.get("HONEY", "91"))
    import check_decoys
    changed = []; short = []; moved = []
    for lv in L:
        n, w, h = lv['id'], lv['w'], lv['h']
        if n <= KEEP:
            if n in POINT_MOVES: lv['moves'] = POINT_MOVES[n]
            continue
        old = (lv['tiles'], lv['sol'], lv['moves'])
        base = lv.get('base_moves', lv['moves']); lv['base_moves'] = base
        lv.setdefault('base_tiles', lv['tiles']); lv.setdefault('base_sol', lv['sol'])
        codes = [c for row in lv['base_tiles'] for c in row.split()]
        k = ['s' if c[0] == 'L' else c[0] for c in codes]
        r = [int(''.join(ch for ch in c[1:] if ch.isdigit()) or 0) for c in codes]
        fixed = ['!' in c for c in codes]
        sol = [int(v) for row in lv['base_sol'] for v in row.split()]
        rng = random.Random(1000 + n)
        turnable = [i for i in range(len(k)) if k[i] in 'sctxe' and not fixed[i]]
        sr = [sol[i] if i in turnable else r[i] for i in range(len(k))]
        wet, filled, _ = flow(k, sr, w, h)
        path = [i for i in turnable if i in wet]
        need = lambda i: next(t for t in range(4) if ops(k[i], (r[i] + t) % 4) == ops(k[i], sol[i]))
        ice = [0] * len(k); fog = [False] * len(k); extra = 0
        mech = []
        ok = modifiers(n, start, honey_at)
        # ice
        if ok["ice"]:
            cand = [i for i in path if need(i) > 0]
            rng.shuffle(cand)
            cnt = 2 if n < 26 else (3 if n < 60 else 4)
            for i in cand[:cnt]:
                ice[i] = 2 if (n >= 60 and rng.random() < 0.35) else 1
                extra += ice[i]
            # from 21: as much ice again on tiles that don't need a turn (decoys, already right),
            # so ice is something to read, not a marker on the answer
            if n >= 21:
                bluff = [i for i in turnable if not ice[i] and (i not in path or need(i) == 0)]
                rng.shuffle(bluff)
                for i in bluff[:cnt]: ice[i] = 1
            if cand: mech.append("ice")
        # leak: a straight on the path becomes a tee with a branch toward a decoy, and that decoy is a
        # leaky pipe pointed at the branch. Solved: the leak turned across, so the branch is a dead end.
        if ok["leak"]:
            cand = [i for i in path if k[i] == 's']
            rng.shuffle(cand); made = 0
            for pc in cand:
                if made >= (1 if n < 50 else 2): break
                y, x = divmod(pc, w)
                so = ops('s', sol[pc])
                for d in rng.sample(range(4), 4):
                    if d in so: continue
                    ny, nx = y + D[d][0], x + D[d][1]
                    if not (0 <= ny < h and 0 <= nx < w): continue
                    di = ny * w + nx
                    if di not in turnable or di in wet or k[di] not in 'sc' or ice[di] or fixed[di]: continue
                    # tee rotation whose openings are the straight's plus d
                    tr = next(t for t in range(4) if ops('t', t) == so | {d})
                    k2, r2, s2 = k[:], sr[:], sol[:]
                    k2[pc] = 't'; r2[pc] = tr; s2[pc] = tr
                    k2[di] = 'L'
                    wr = next(t for t in (0, 1) if (d + 2) % 4 in ops('L', t))
                    dr = 1 - wr
                    r2[di] = dr; s2[di] = dr
                    if flow(k2, r2, w, h)[1] != filled or flow(k2, r2, w, h)[2]: continue
                    r3 = r2[:]; r3[di] = wr
                    if di not in flow(k2, r3, w, h)[2]: continue
                    r0 = (tr + rng.choice([1, 2, 3])) % 4
                    k[pc] = 't'; sol[pc] = tr; r[pc] = r0
                    k[di] = 'L'; sol[di] = dr; r[di] = wr
                    sr = [sol[i] if i in turnable else r[i] for i in range(len(k))]
                    wet, filled, _ = flow(k, sr, w, h)
                    made += 1; extra += 2
                    break
            if made: mech.append("leak")
        path = [i for i in turnable if i in wet]
        # fog
        if ok["fog"]:
            springs = [i for i in range(len(k)) if k[i] in 'SH']
            def near_spring(i):
                y, x = divmod(i, w)
                return any(abs(y - sy) + abs(x - sx) <= 1 for sy, sx in (divmod(s, w) for s in springs))
            cand = [i for i in range(len(k)) if k[i] in 'sctxeL' and not near_spring(i)]
            rng.shuffle(cand)
            for i in cand[:max(4, len(cand) * 3 // 10)]: fog[i] = True
            extra += 2; mech.append("fog")
        # gate (from 46): straights on the path become closed sluice gates (fixed direction, a tap opens them)
        if ok["gate"]:
            cand = [i for i in path if k[i] == 's' and not ice[i] and not fixed[i]]
            rng.shuffle(cand)
            cnt = 1 if n < 70 else 2
            for i in cand[:cnt]:
                k[i] = 'g'; r[i] = sol[i]; extra += 1
            if cand: mech.append("gate")
        # counting tiles (from 121): path tiles that need k >= 1 turns; N = k + 1 (spare) or N = k (exact)
        cnt = [0] * len(k)
        def rows_of():
            rows, srows = [], []
            for y in range(h):
                cs, ss = [], []
                for x in range(w):
                    i = y * w + x
                    c = f"{k[i]}{r[i]}" + ("!" if fixed[i] else "") + "*" * ice[i] + ("?" if fog[i] else "") + (f"^{cnt[i]}" if cnt[i] else "")
                    cs.append(c); ss.append(str(sol[i]))
                rows.append(" ".join(cs)); srows.append(" ".join(ss))
            return rows, srows
        spare, exact = count_plan(n)
        if spare + exact:
            crng = random.Random(7000 + n); crng.random()
            cand = [i for i in path if k[i] in 'sct' and not fixed[i] and not ice[i] and not fog[i] and need(i) >= 1]
            crng.shuffle(cand)
            taken = []
            def near(i):
                return any(abs(i // w - j // w) + abs(i % w - j % w) <= 1 for j in taken)
            def pick(fits, prefer):
                # a tile that is not next to another counting tile and has the preferred turn count, if there is one
                pool = [i for i in cand if i not in taken and fits(i)]
                for test in (lambda i: prefer(i) and not near(i), lambda i: not near(i), prefer, lambda i: True):
                    got = [i for i in pool if test(i)]
                    if got: return got[0]
                return None
            want1 = 1 if n == COUNT else 2            # the first lesson: one tap is right, a second jams it
            for _ in range(spare):
                i = pick(lambda i: need(i) <= 2, lambda i: need(i) == want1 if n in (COUNT, COUNT + 1) else True)
                if i is None: break
                cnt[i] = need(i) + 1; taken.append(i)
            for _ in range(exact):
                # 2 or 3 on the tile looks like a tile with a spare turn; a 1 could only be exact
                i = pick(lambda i: True, lambda i: need(i) >= 2)
                if i is None: break
                cnt[i] = need(i); taken.append(i)
            # False jams: the game calls a counting tile jammed when it can no longer reach the STORED solution.
            # A tile with a spare turn that some other way through the board uses one turn further would be
            # called jammed on a board that can still be won. The searcher (no slips) plays the level; a spare
            # tile it jams on gives its spare turn to another tile (or becomes exact: an exact tile can't pass).
            import bot_playtest as bot
            noslip = dict(bot.SEARCH, wander=0, over=0)
            given = set(taken)
            for _ in range(6):
                trial = {"id": n, "w": w, "h": h, "moves": 4 * (base + extra) + 20, "tiles": rows_of()[0], "sol": rows_of()[1]}
                frng = random.Random(9000 + n); jams = {}
                for _ in range(FALSE_JAM_RUNS):
                    o = {}
                    if bot.play_search(trial, frng, noslip, out=o)[0] == 'jam': jams[o["jam"]] = jams.get(o["jam"], 0) + 1
                amb = [i for i, c in jams.items() if c >= 2 and cnt[i] > need(i)]
                if not amb: break
                for i in amb:
                    moved.append((n, i))
                    if n <= 140 or n in (COUNT, COUNT + 1):
                        cnt[i] = 0; taken.remove(i)          # the forgiving band has no exact tiles
                    else:
                        cnt[i] = need(i)
                    j = pick(lambda j: need(j) <= 2 and j not in given, lambda j: True)
                    if j is not None: cnt[j] = need(j) + 1; taken.append(j); given.add(j)
            if len(taken) < spare + exact: short.append((n, len(taken), spare + exact))
            if taken: mech.append("count")
        # write back
        rows, srows = rows_of()
        lv['tiles'] = rows; lv['sol'] = srows
        lv['moves'] = base + extra
        lv['need'] = sum(need(i) + (ice[i] if need(i) else 0) for i in path if k[i] != 'g') + sum(1 for i in range(len(k)) if k[i] in 'Lg')
        count_on = "count" in mech
        lv['mech'] = [m for m in mech if m != "count"] + lv.get('mech2', []) + (["count"] if count_on else [])
        # check: start not solved, solution solves
        fr = [sol[i] if (k[i] in 'sctxeL' and not fixed[i]) else r[i] for i in range(len(k))]
        wt, fl, lk = flow(['h' if x == 'g' else x for x in k], fr, w, h)
        goals = {i for i in range(len(k)) if k[i] in 'PGQM'}
        assert fl == goals and not lk, f"level {n} broken"
        # a decoy that could spoil the solved level in some rotation becomes a rock (hints only fix path tiles)
        for _ in range(12):
            off = check_decoys.offenders(lv)
            if off == ['base']:
                # already as the decoys lie the solved level is spoiled: the decoys the liquid runs into go first
                off = check_decoys.wet_decoys(lv)[:1]
                assert off, f"level {n}: the solution does not hold"
            if not off: break
            for i in off:
                y, x = divmod(i, w); row = lv['tiles'][y].split(); row[x] = 'R0'; lv['tiles'][y] = ' '.join(row)
        assert not check_decoys.offenders(lv), n
        lv['moves'] = max(lv['moves'], lv['need'] + 3)   # the bot sets the real budget later
        if (lv['tiles'], lv['sol']) == old[:2]: lv['moves'] = old[2]      # nothing changed: the calibrated budget stays
        else: changed.append(n)
        assert lv['need'] <= lv['moves'], n
    import bot_playtest as bot
    bot.save(data)
    from collections import Counter
    print(Counter(m for lv in L for m in lv['mech']), "first:", {m: min(lv['id'] for lv in L if m in lv['mech']) for m in ("ice", "leak", "fog", "gate", "mill", "honey", "count")})
    print("rebuilt with new tiles (need calibration):", len(changed), changed[:12], "..." if len(changed) > 12 else "")
    if short: print("fewer counting tiles than planned (level, got, planned):", short)
    print("spare turns moved off tiles that another way through the board would jam:", len(moved), "on", len({a for a, _ in moved}), "levels")

if __name__ == "__main__":
    main()
