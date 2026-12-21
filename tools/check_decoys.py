#!/usr/bin/env python3
"""Every decoy (a turnable tile off the solution path) must be harmless in ALL 4 rotations:
with the path solved, turning one decoy must never spoil the solution (leak into a goal, mix liquids,
open a leak). Otherwise a player can dead-end, because hints only fix path tiles.
Usage: python3 tools/check_decoys.py [--fix]   (--fix turns offending decoys into rocks)"""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bot_playtest as b

def solved(lv):
    t = b.parse(lv['tiles']); sol = [int(v) for r in lv['sol'] for v in r.split()]
    for x in t:
        if x[0] == 'g': x[0] = 'h'
    s = [list(x) for x in t]
    for i, x in enumerate(s): x[1] = sol[i]
    return t, s, sol

def ok(s, w, h):
    _, f, bad = b.flow(s, w, h)
    return f == {i for i, x in enumerate(s) if x[0] in b.TARGETS} and not bad

def offenders(lv):
    w, h = lv['w'], lv['h']; t, s, sol = solved(lv)
    wet, _, _ = b.flow(s, w, h)
    base = [list(x) for x in t]
    for i, x in enumerate(base):
        if i in wet or x[0] == 'L': x[1] = sol[i]
    if not ok(base, w, h): return ['base']
    bad = []
    for i, x in enumerate(base):
        if i in wet or x[0] in 'SHPGQMRLgh' or not b.B.get(x[0]): continue
        for r in range(4):
            u = [list(y) for y in base]; u[i][1] = r
            if not ok(u, w, h): bad.append(i); break
    return bad

def wet_decoys(lv):
    """decoys the liquid runs into when the path is solved and the decoys lie as they start"""
    w, h = lv['w'], lv['h']; t, s, sol = solved(lv)
    wet, _, _ = b.flow(s, w, h)
    base = [list(x) for x in t]
    for i, x in enumerate(base):
        if i in wet or x[0] == 'L': x[1] = sol[i]
    wet2, _, _ = b.flow(base, w, h)
    return sorted(i for i in wet2 if i not in wet and base[i][0] in 'sctxe' and not base[i][2])

if __name__ == "__main__":
    p = os.path.join(b.ROOT, "PandaFalls/Resources/levels.json"); d = json.load(open(p))
    fix = '--fix' in sys.argv; found = {}
    for lv in d['levels']:
        o = offenders(lv)
        if o: found[lv['id']] = o
        if fix and o and o != ['base']:
            for i in o:
                y, x = divmod(i, lv['w']); row = lv['tiles'][y].split(); row[x] = 'R0'; lv['tiles'][y] = ' '.join(row)
    if fix: json.dump(d, open(p, 'w'), separators=(',', ':'))
    print(found)
