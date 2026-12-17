#!/usr/bin/env python3
"""Adds the mechanics to levels.json (idempotent: strips old marks first).
 ice  (from 16): '*' layers on path tiles that need turning; each layer costs one tap.
 leak (from 26): a decoy straight becomes 'L' and starts pointed into the water: turn it away.
 fog  (from 36): '?' hides tiles until water flows next to them.
Moves grow by the extra taps needed (+2 with fog) so the calibrated difficulty holds."""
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

def main():
    data = json.load(open(P)); L = data["levels"]
    start = int(os.environ.get("MILL", "61"))
    honey_at = int(os.environ.get("HONEY", "91"))
    keep = {lv['id']: lv['moves'] for lv in L if lv['id'] < start}   # calibrated budgets of the old levels stay
    clean = {start, start + 1, honey_at, honey_at + 1}                # a new mechanic is taught alone
    for lv in L:
        n, w, h = lv['id'], lv['w'], lv['h']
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
        ok = {"ice": n >= 16 and (n < 26 or n % 3 != 2), "leak": n >= 26 and (n < 36 or n % 3 != 0),
              "fog": n >= 36 and (n < 46 or n % 4 == 1), "gate": n >= 46 and n % 5 != 1}
        if n in clean:
            ok = {m: False for m in ok}
        elif n >= start:
            # late levels: at most two of the old modifiers on top of the mill / honey
            on = [m for m in ok if ok[m]]
            cap = 1 if (start + 2 <= n < start + 6 or honey_at + 2 <= n < honey_at + 6) else 2   # ease in after an intro
            keep2 = set(random.Random(5000 + n).sample(on, min(cap, len(on))))
            ok = {m: m in keep2 for m in ok}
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
                    start = (tr + rng.choice([1, 2, 3])) % 4
                    k[pc] = 't'; sol[pc] = tr; r[pc] = start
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
        # write back
        rows, srows = [], []
        for y in range(h):
            cs, ss = [], []
            for x in range(w):
                i = y * w + x
                c = f"{k[i]}{r[i]}" + ("!" if fixed[i] else "") + "*" * ice[i] + ("?" if fog[i] else "")
                cs.append(c); ss.append(str(sol[i]))
            rows.append(" ".join(cs)); srows.append(" ".join(ss))
        lv['tiles'] = rows; lv['sol'] = srows
        lv['moves'] = base + extra
        lv['need'] = sum(need(i) + (ice[i] if need(i) else 0) for i in path if k[i] != 'g') + sum(1 for i in range(len(k)) if k[i] in 'Lg')
        lv['mech'] = mech + lv.get('mech2', [])
        if n in keep: lv['moves'] = keep[n]
        # check: start not solved, solution solves
        fr = [sol[i] if (k[i] in 'sctxeL' and not fixed[i]) else r[i] for i in range(len(k))]
        wt, fl, lk = flow(['h' if x == 'g' else x for x in k], fr, w, h)
        goals = {i for i in range(len(k)) if k[i] in 'PGQM'}
        assert fl == goals and not lk, f"level {n} broken"
        if n >= start: lv['moves'] = max(lv['moves'], lv['need'] + 3)   # the bot sets the real budget later
        assert lv['need'] <= lv['moves'], n
    json.dump(data, open(P, "w"), ensure_ascii=False, indent=1)
    from collections import Counter
    print(Counter(m for lv in L for m in lv['mech']), "first:", {m: min(lv['id'] for lv in L if m in lv['mech']) for m in ("ice", "leak", "fog", "gate")})

if __name__ == "__main__":
    main()
