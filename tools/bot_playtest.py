#!/usr/bin/env python3
"""Bot playtest over all levels. Four bots play each level many times:

 novice / average / strong  know the solution ("sol") and turn path tiles toward it; their mistakes are
                            wasted turns on decoys and over-turning (SKILL below).
 searcher                   does NOT know the solution: it pulls the water from the wet front toward
                            the nearest unfilled target, tile by tile (see play_search).

Counting tiles ("c3^2"): every turn spends one of the N turns, at 0 the tile stays. A counting tile on
the path that is wrong and can no longer reach its right position is "jammed": the attempt is lost
(the game offers a free restart) unless a "turn" booster is used. Players slow down on counting
tiles, so the over-turn chance on them is COUNT_CARE x the usual one.

 python3 tools/bot_playtest.py                      report -> reports/bot_playtest.md
 FROM=121 TO=300 CALIBRATE=1 python3 tools/bot_playtest.py   move budgets from the average bot, then the report
 RUNS=200 SRUNS=150 JOBS=4                          runs per level (sol bots / searcher), processes
 LEVELS_JSON=/tmp/copy.json OUT=/tmp/report.md      what-if runs on a copy (JAM_WEIGHT=0.5: a jam counts as half a loss)
"""
import json, random, statistics, os, sys, hashlib, heapq

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEVELS = os.environ.get("LEVELS_JSON") or os.path.join(ROOT, "PandaFalls/Resources/levels.json")   # LEVELS_JSON: play a copy (what-if runs)

def load():
    return json.load(open(LEVELS))

def save(data):
    """levels.json is written compactly (one line), like the app ships it"""
    json.dump(data, open(LEVELS, "w"), separators=(",", ":"))

L = load()["levels"]
INTRO = set()
B = {'s': {3, 1}, 'L': {3, 1}, 'g': set(), 'h': {3, 1}, 'c': {3, 2}, 't': {3, 1, 2}, 'x': {0, 1, 2, 3}, 'e': {3}, 'S': {3}, 'P': {0, 1, 2, 3}, 'G': {0, 1, 2, 3}, 'R': set(),
     'M': {0, 1, 2, 3}, 'H': {3}, 'Q': {0, 1, 2, 3}}
GOALS = 'PGQ'          # liquid stops here
TARGETS = 'PGQM'       # must be reached (mill passes water on)
D = [(-1, 0), (0, 1), (1, 0), (0, -1)]
OPS = {k: [frozenset((d + r) % 4 for d in v) for r in range(4)] for k, v in B.items()}
ops = lambda k, r: OPS[k][r % 4]
KIND, ROT, FIX, ICE, FOG, CNT = range(6)
COUNTABLE = 'sct'      # kinds the generator puts a counter on (the engine also accepts x and e)

def parse(rows):
    """[kind, rot, fixed, ice, fog, count] per cell; count = -1 for an ordinary tile, else turns left."""
    out = []
    for r in rows:
        for c in r.split():
            body, _, cnt = c.partition('^')
            n = -1
            if cnt and c[0] in 'sctxe':
                n = int(''.join(ch for ch in cnt if ch.isdigit()) or 0)
            out.append([c[0], int(''.join(ch for ch in body[1:] if ch.isdigit()) or 0), '!' in body, body.count('*'), '?' in body, n])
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
    hs = [i for i, x in enumerate(t) if x[0] == 'H']
    if not hs:
        return ww | set(), wr, wl
    hw, hr, hl = spread(t, w, h, hs)
    filled = set(); bad = set(wl | hl | (ww & hw))
    for c in wr | hr:
        good = (c in hr and c not in wr) if t[c][0] == 'Q' else (c in wr and c not in hr)
        (filled if good else bad).add(c)
    return ww | hw, filled, bad

SKILL = {"novice": (0.45, 0.35), "average": (0.25, 0.2), "strong": (0.1, 0.08)}  # (decoy-turn chance, overshoot chance)
COUNT_CARE = 0.5       # over-turn chance on a counting tile, as a share of the usual one
TURN = 'sctxeLgh'

_INFO = {}
def info(lv):
    """What the game knows about a level: solution, path tiles (the game's pathCells), decoys, targets."""
    key = (tuple(lv['tiles']), tuple(lv['sol']))
    v = _INFO.get(key)
    if v is None:
        w, h = lv['w'], lv['h']; t = parse(lv['tiles']); sol = [int(v) for r in lv['sol'] for v in r.split()]
        goals = {i for i, x in enumerate(t) if x[0] in TARGETS}
        st = [['h' if x[0] == 'g' else x[0], sol[i] if (x[0] in TURN and not x[2]) else x[1], x[2], 0, False, -1] for i, x in enumerate(t)]
        path = [i for i in flow(st, w, h)[0] if t[i][0] in TURN and not t[i][2]] + [i for i, x in enumerate(t) if x[0] == 'L' and not x[2]]
        inpath = set(path)
        decoys = [i for i, x in enumerate(t) if x[0] in TURN and not x[2] and i not in inpath]
        if len(_INFO) > 4000: _INFO.clear()
        v = _INFO[key] = (sol, path, decoys, goals)
    return v

def is_right(x, s):
    return x[0] == 'h' if x[0] in 'gh' else ops(x[0], x[1]) == ops(x[0], s)

def taps_to_right(x, s):
    """paid taps this tile still needs (ice layers, then turns; a closed gate: one)"""
    if x[0] in 'gh': return 0 if x[0] == 'h' else 1
    k = next(j for j in range(4) if ops(x[0], x[1] + j) == ops(x[0], s))
    return k + (x[3] if k else 0)

def jammed(t, path, sol):
    """the game's LevelDef.jammed: a counting tile on the path that is wrong and cannot get right any more"""
    for i in path:
        x = t[i]
        if x[5] < 0: continue
        want = ops(x[0], sol[i])
        if ops(x[0], x[1]) == want: continue
        if not any(ops(x[0], x[1] + j) == want for j in range(1, x[5] + 1)): return i
    return None

def tap_tile(x):
    """One tap as the game plays it. Returns the moves it cost (0: fog reveal or a stuck counting tile)."""
    if x[4]: x[4] = False; return 0                    # fog: the first tap reveals, free
    if x[5] == 0: return 0                             # counting tile with no turns left: nothing happens
    if x[3] > 0: x[3] -= 1; return 1                   # ice layer breaks
    if x[0] in 'gh': x[0] = 'h' if x[0] == 'g' else 'g'; return 1   # gate opens/closes
    x[1] = (x[1] + 1) % 4
    if x[5] > 0: x[5] -= 1
    return 1

class Attempt:
    """One attempt of a solution-knowing bot. It can be resumed after a loss (add_moves) and takes
    boosters (fix_one / hammer / compass) so the journey simulation can play the real economy."""

    def __init__(self, lv, skill, rng, bonus=0, rates=None):
        self.lv = lv; self.w, self.h = lv['w'], lv['h']
        self.t = parse(lv['tiles'])
        self.sol, self.path, self.decoys, self.goals = info(lv)
        self.moves = lv['moves'] + bonus
        self.pdec, self.pover = rates or SKILL[skill]
        self.rng = rng
        self.state = 'playing'       # playing / won / lost (out of moves) / jam (a counting tile is stuck wrong)
        self.taps = 0                # paid taps made (for the session clock)
        self.focus = None            # tile the compass points at
        self.hook = None             # called before every tap (the journey uses boosters here)

    def won(self):
        _, f, lk = flow(self.t, self.w, self.h)
        return f == self.goals and not lk

    def wrong(self):
        t, sol = self.t, self.sol
        return [i for i in self.path if not is_right(t[i], sol[i])]

    def taps_needed(self):
        t, sol = self.t, self.sol
        return sum(taps_to_right(t[i], sol[i]) for i in self.path)

    def tap(self, i):
        c = tap_tile(self.t[i])
        self.moves -= c; self.taps += c

    def run(self):
        """plays until the level is won, the moves run out or a counting tile jams"""
        t, sol, path, decoys, rng = self.t, self.sol, self.path, self.decoys, self.rng
        if self.state != 'playing': return self.state
        guard = 0
        while self.moves > 0 and guard < 2000:
            guard += 1
            if self.won(): self.state = 'won'; return 'won'
            if self.hook:
                self.hook(self)
                if self.state != 'playing': return self.state
            # the player can't judge a fogged tile: it reveals fogged path tiles first
            wrong = [i for i in path if t[i][4] or not is_right(t[i], sol[i])]
            if not wrong: break
            if self.focus is not None and self.focus in wrong:
                i = self.focus                                   # the compass shows the tile: no stray tap, no slip
            elif decoys and rng.random() < self.pdec:
                i = rng.choice(decoys)
            else:
                i = rng.choice(wrong)
                x = t[i]
                if x[0] not in 'gh' and not x[4] and x[3] == 0:
                    slip = rng.random() < (self.pover if x[5] < 0 else self.pover * COUNT_CARE)
                    if slip and x[5] != 1 and ops(x[0], (x[1] + 1) % 4) == ops(x[0], sol[i]):
                        self.tap(i)                              # lands right but taps again by mistake
                        if self.moves == 0: break
            counted = t[i][5] >= 0
            self.tap(i)
            if counted and jammed(t, path, sol) is not None:
                self.state = 'jam'; return 'jam'
        self.state = 'won' if self.won() else 'lost'
        return self.state

    # --- what the economy can do to an attempt ---
    def add_moves(self, n):
        """+5 for gems / +3 for a video on the lose popup"""
        if self.state == 'lost':
            self.moves += n; self.state = 'playing'

    def fix_one(self):
        """the "turn" booster (GameSession.fixOne): a jammed tile first, then the hinted one, then the first wrong"""
        if self.state not in ('playing', 'jam'): return False
        wrong = self.wrong()
        if not wrong: return False
        j = jammed(self.t, self.path, self.sol)
        i = j if j is not None else (self.focus if self.focus in wrong else min(wrong))
        x = self.t[i]; x[3] = 0; x[4] = False
        if x[0] in 'gh': x[0] = 'h'
        else: x[1] = next(r for r in range(4) if ops(x[0], r) == ops(x[0], self.sol[i]))
        self.focus = None
        self.state = 'playing'
        if jammed(self.t, self.path, self.sol) is not None: self.state = 'jam'
        elif self.won(): self.state = 'won'
        return True

    def hammer(self):
        n = 0
        for _ in range(3):
            if self.state in ('playing', 'jam') and self.fix_one(): n += 1
        return n > 0

    def compass(self):
        wrong = [i for i in self.wrong() if self.t[i][5] != 0]
        if self.state != 'playing' or not wrong: return False
        self.focus = min(wrong); return True

def play(lv, skill, rng):
    a = Attempt(lv, skill, rng)
    return a.run() == 'won', a.moves

# ---------------------------------------------------------------------------------------------
# The searcher: no "sol". It sees the board (fogged tiles are unknown until revealed), knows where the
# targets are and what each tile can do. Each step it traces a way for the liquid from the spring to
# every target (a tree: the nearest target first, then branches off what is already traced), using
# the tiles as they lie wherever it can, and turns the traced tile closest to the spring that is
# still wrong until the flow continues.
# Its hands are the average bot's: the same chance of a stray tap on a tile it does not need (wander)
# and of one turn too many (over), so the gap between the two bots is what knowing the stored
# solution is worth (or costs: the searcher may find a cheaper way than the stored one).
# Its eyes: a wrong idea of what is cheapest (noise per tile, kept for the whole attempt).
# Backtracking is limited: when a target cannot be joined to what is traced it traces again, that
# target first and the ways just tried (how each tile was used) looking worse ("penalty"), up to
# "retrace" times; then it makes a blind tap near the water with fresh eyes (new noise); after
# "backtrack" blind taps it gives up. A spoiled state (leak, mixed liquids, wrong liquid in a goal)
# is repaired first: finish or re-turn a traced tile, else one tap on a wet tile.
SEARCH = {"wander": SKILL["average"][0], "over": SKILL["average"][1], "noise": 2.0, "step": 0.35, "fog": 1.5, "retrace": 40, "penalty": 3.0, "backtrack": 8}

_NB = {}
def neighbours(w, h):
    v = _NB.get((w, h))
    if v is None:
        v = _NB[(w, h)] = [[(c + D[d][0] * w + D[d][1]) if (0 <= c // w + D[d][0] < h and 0 <= c % w + D[d][1] < w) else -1
                            for d in range(4)] for c in range(w * h)]
    return v

ALL4 = frozenset(range(4))
def _options(x):
    """(taps, openings) for every position the tile can be brought to by tapping it, cheapest first"""
    k = x[0]
    if k == 'g': return [(1, OPS['h'][x[1] % 4])]                 # a closed gate: one tap opens it, it never turns
    if k == 'h': return [(0, OPS['h'][x[1] % 4])]
    out = [(0, OPS[k][x[1] % 4])]
    if x[2] or x[5] == 0 or k not in 'sctxe': return out
    for j in (1, 2, 3):
        if x[5] > 0 and j > x[5]: break
        out.append((j + x[3], OPS[k][(x[1] + j) % 4]))
    return out

def _taps_for(x, need, fog):
    """fewest taps that bring the tile to a position open on every side in `need` (None: impossible)"""
    if x[0] == 'M': return 0
    if x[4]: return fog                                           # fogged: kind unknown, a guess
    for taps, o in _options(x):
        if need <= o: return taps
    return None

def _tree(t, nb, src, want, blocked, noise, prm, order=None, pen=None):
    """Traces a tree from the sources to every wanted target (nearest first; Dijkstra over
    (cell, side entered), cost = taps + a little per tile + noise). `order`: take the targets in this
    order first. Returns ({cell: sides used}, {cell: depth}) or (None, targets that could not be joined)."""
    used = {s: set() for s in src}; depth = {s: 0 for s in src}
    left = set(want); fog = prm["fog"]; step = prm["step"]
    order = list(order or []); pen = pen or {}
    while left:
        goal = {order.pop(0)} if order else left
        heap = []; best = {}; back = {}; cnt = 0
        for c, u in used.items():
            x = t[c]
            if x[0] in GOALS: continue
            base = _taps_for(x, u, fog)
            if base is None: continue
            for d in range(4):
                if d in u: continue
                n = nb[c][d]
                if n < 0 or n in used or n in blocked: continue
                tp = _taps_for(x, u | {d}, fog)
                if tp is None: continue
                key = (n, (d + 2) % 4); g = tp - base
                if g < best.get(key, 1e9):
                    best[key] = g; back[key] = (None, c, d); cnt += 1
                    heapq.heappush(heap, (g, cnt, key, 1 << n))
        found = None; done = set()
        while heap:
            g, _, key, mask = heapq.heappop(heap)
            if key in done: continue
            done.add(key)
            n, e = key
            if n in goal or (t[n][0] == 'M' and n in left): found = key; break   # a mill on the way is joined first
            x = t[n]
            if x[0] in 'RSHPGQMLe': continue
            for taps, o in ([(fog, ALL4)] if x[4] else _options(x)):
                if e not in o: continue
                for d in o:
                    if d == e: continue
                    m = nb[n][d]
                    if m < 0 or m in used or m in blocked or mask >> m & 1: continue   # no way crosses itself
                    key2 = (m, (d + 2) % 4)
                    # a locked tile is a given: it costs nothing to follow
                    g2 = g + pen.get((n, e, d), 0) + (0 if x[2] else taps + step + noise[n])
                    if g2 < best.get(key2, 1e9) and key2 not in done:
                        best[key2] = g2; back[key2] = (key, n, d); cnt += 1
                        heapq.heappush(heap, (g2, cnt, key2, mask | 1 << m))
        if found is None: return None, (sorted(goal), [(c, u) for c, u in used.items() if len(u) > 1 and t[c][0] not in 'SHM'])
        chain = []; key = found
        while key is not None:
            prev, cell, d = back[key]
            chain.append((cell, d, key)); key = prev
        for cell, d, (nxt, e) in reversed(chain):
            used[cell].add(d)
            used.setdefault(nxt, set()).add(e)
            depth[nxt] = depth[cell] + 1
        if found[0] not in goal: order.insert(0, next(iter(goal)))
        left.discard(found[0])
    return used, depth

def play_search(lv, rng, prm=SEARCH, bonus=0, out=None):
    """One attempt of the searcher. Returns (state, moves_left): state = won / lost / jam.
    `out` (a dict) gets the jammed cell under "jam"."""
    w, h = lv['w'], lv['h']; t = parse(lv['tiles']); nb = neighbours(w, h)
    sol, gpath, _, goals = info(lv)          # sol is used ONLY for the game's own "tile is jammed" verdict
    moves = lv['moves'] + bonus
    springs = [i for i, x in enumerate(t) if x[0] == 'S']; hives = [i for i, x in enumerate(t) if x[0] == 'H']
    wtargets = {i for i in goals if t[i][0] != 'Q'}; htargets = goals - wtargets
    fresh = lambda: [rng.random() * prm["noise"] for _ in t]
    noise = fresh()
    blind = 0; guard = 0; strays = []

    def paid_taps(i, n, slip):
        """taps tile i n times (ice first). Its slips are the average bot's: before every tap a chance
        to tap some tile off the trace instead (wander), and at the end a chance of one tap too many (over)."""
        nonlocal moves
        x = t[i]; counted = x[5] >= 0
        if slip and x[0] not in 'gh' and rng.random() < (prm["over"] * (COUNT_CARE if counted else 1)): n += 1
        k = 0; guard2 = 0
        while k < n and moves > 0 and guard2 < 60:
            guard2 += 1
            if slip and strays and rng.random() < prm["wander"]:
                moves -= tap_tile(t[rng.choice(strays)]); continue
            c = tap_tile(x)
            if c == 0: break                          # a counting tile that ran out of turns
            moves -= c; k += 1
        if counted and jammed(t, gpath, sol) is not None:
            if out is not None: out["jam"] = jammed(t, gpath, sol)
            return True
        return False

    def blind_tap(own):
        nonlocal blind, noise
        blind += 1
        if blind > prm["backtrack"]: return 'lost'
        cands = [i for i in range(len(t)) if t[i][0] in 'sctxe' and not t[i][2] and t[i][5] < 0 and not t[i][4]
                 and (i in own or any(n in own for n in nb[i] if n >= 0))]
        if not cands: return 'lost'
        noise = fresh()
        i = rng.choice(cands)
        paid_taps(i, 1 + t[i][3], False)
        return None

    while moves > 0 and guard < 600:
        guard += 1
        ww, wr, wl = spread(t, w, h, springs)
        hw, hr, hl = spread(t, w, h, hives) if hives else (set(), set(), set())
        for c in ww | hw:                             # fog lifts next to the water
            for n in nb[c]:
                if n >= 0 and t[n][4]: t[n][4] = False
        filled = {c for c in wr | hr if ((c in hr and c not in wr) if t[c][0] == 'Q' else (c in wr and c not in hr))}
        bad = wl | hl | (ww & hw) | ((wr | hr) - filled)
        if filled == goals and not bad: return 'won', moves
        own = ww | hw
        plan = None
        first = {id(springs): [], id(hives): []}; pen = {}
        for go in range(prm["retrace"]):
            order = [(springs, wtargets), (hives, htargets)] if (not hives or rng.random() < 0.5) else [(hives, htargets), (springs, wtargets)]
            cells = {}; deep = {}; ok = True
            for src, want in order:
                if not src or not want: continue
                blocked = (hw if src is springs else ww) | set(cells)
                used, deep2 = _tree(t, nb, src, want, blocked, noise, prm, first[id(src)], pen)
                if used is None:
                    # a target could not be joined to what was traced: trace again with that target first
                    # and the ways traced so far look worse now (they led nowhere)
                    ok = False
                    miss = rng.choice(deep2[0]); f = first[id(src)]
                    if miss in f: f.remove(miss)
                    f.insert(0, miss)
                    for c, u in deep2[1]:
                        for e in u:
                            for d in u:
                                if e != d: pen[(c, e, d)] = pen.get((c, e, d), 0) + prm["penalty"] * rng.random() * (1 + go / 8)
                    break
                cells.update(used); deep.update(deep2)
            if ok: plan = cells; break
        # tiles a stray tap can land on: anything turnable the trace does not use (the average bot's "decoys")
        strays = [i for i, x in enumerate(t) if x[0] in 'sctxe' and not x[2] and x[5] < 0 and not (plan and i in plan)]
        todo = []
        if plan:
            for c, u in plan.items():
                x = t[c]
                if x[0] in 'SHMPGQ': continue
                n = _taps_for(x, u, prm["fog"])
                if n: todo.append((deep[c], rng.random(), c, n))
        if bad:
            # Something is spoiled (a leak, the two liquids met, a goal got the wrong liquid).
            def after(i, n):
                x = t[i]; keep = x[:]
                for _ in range(n): tap_tile(x)
                _, f2, b2 = flow(t, w, h)
                x[:] = keep
                return (len(b2), -len(f2))
            best = (len(bad), -len(filled)); pick = None
            # 1. finishing a traced tile the liquid already runs through may be the cure, or the same
            #    tile turned another way that still serves the trace
            tries = [(c, n) for _, _, c, n in todo if c in own and not t[c][4]]
            if plan:
                for c, u in plan.items():
                    x = t[c]
                    if c in own and x[0] in 'sctxe' and not x[2] and x[5] != 0 and not x[4]:
                        tries += [(c, j + x[3]) for j in (1, 2, 3) if u <= OPS[x[0]][(x[1] + j) % 4] and (x[5] < 0 or j <= x[5])]
            for c, n in tries:
                sc = after(c, n)
                if sc < best: best = sc; pick = (c, n, True)
            if pick is None:
                # 2. one tap on a wet tile off the trace (turn the leak away, a decoy that joins the two liquids), then any wet tile
                cands = [i for i in own if t[i][0] in TURN and not t[i][2] and t[i][5] != 0 and not t[i][3]]
                rng.shuffle(cands)
                cands.sort(key=lambda i: bool(plan) and i in plan)
                for i in cands:
                    sc = after(i, 1)
                    if sc < best: best = sc; pick = (i, 1, False)
                    if pick and not (plan and i in plan): break
            if pick is None:
                st = blind_tap(own)
                if st: return st, moves
            elif paid_taps(pick[0], pick[1], pick[2]): return 'jam', moves
            continue
        act = min(todo) if todo else None
        if act is None:
            # nothing to trace (or all traced tiles lie right and still it does not flow): a blind tap near the water
            st = blind_tap(own)
            if st: return st, moves
            continue
        _, _, c, n = act
        if t[c][4]:
            t[c][4] = False; continue                 # reveal the fogged tile first (free), then look again
        if paid_taps(c, n, True): return 'jam', moves
    ww, filled, bad = flow(t, w, h)
    return ('won' if filled == goals and not bad else 'lost'), moves

# ---------------------------------------------------------------------------------------------
def count_tiles(lv):
    """(tiles with one spare turn, tiles with exactly the turns they need)"""
    t = parse(lv['tiles']); sol = [int(v) for r in lv['sol'] for v in r.split()]
    s1 = s0 = 0
    for i, x in enumerate(t):
        if x[5] < 0: continue
        k = next(j for j in range(4) if ops(x[0], x[1] + j) == ops(x[0], sol[i]))
        if x[5] > k: s1 += 1
        else: s0 += 1
    return s1, s0

def jam_ceiling(lv, skill="average"):
    """best win rate the bot can have on this level whatever the budget: every tile with a spare turn can be over-turned"""
    return (1 - SKILL[skill][1] * COUNT_CARE) ** count_tiles(lv)[0]

def intro_levels(levels=None):
    """the first two levels of every mechanic (they teach, they don't test)"""
    first = {}
    for lv in sorted(levels or L, key=lambda l: l["id"]):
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

# How much a jammed attempt counts as a loss when budgets are calibrated. 1 = fully (round 17, A13: "the
# average bot holds 65-72 %" with jams as losses). A jam costs no life, so with 1 the budgets get generous
# and fewer attempts end out of moves; JAM_WEIGHT=0.5 is the what-if of reports/bot_profiles.md.
JAM_WEIGHT = float(os.environ.get("JAM_WEIGHT", "1"))

def want_rate(lv):
    """the target, but never above what the counting tiles leave reachable"""
    return min(target(lv["id"]), 1 - JAM_WEIGHT * (1 - jam_ceiling(lv)) - 0.04)

def _level_stats(args):
    lv, runs, sruns, seed = args
    r = {"id": lv["id"], "size": f'{lv["w"]}x{lv["h"]}', "moves": lv["moves"], "need": lv["need"], "mech": lv.get("mech", []),
         "count": count_tiles(lv)}
    for s in SKILL:
        rng = random.Random(f"{seed}/{lv['id']}/{s}")
        res = []
        for _ in range(runs):
            a = Attempt(lv, s, rng); a.run(); res.append((a.state, a.moves))
        r[s] = sum(1 for st, _ in res if st == 'won') / runs
        r[s + "_jam"] = sum(1 for st, _ in res if st == 'jam') / runs
        r[s + "_left"] = statistics.mean(m for st, m in res if st == 'won') if any(st == 'won' for st, _ in res) else 0
    rng = random.Random(f"{seed}/{lv['id']}/searcher")
    res = [play_search(lv, rng) for _ in range(sruns)]
    r["searcher"] = sum(1 for st, _ in res if st == 'won') / max(1, sruns)
    r["searcher_jam"] = sum(1 for st, _ in res if st == 'jam') / max(1, sruns)
    r["searcher_gaveup"] = sum(1 for st, m in res if st == 'lost' and m > 0) / max(1, sruns)
    return r

def pool_map(fn, items):
    jobs = int(os.environ.get("JOBS", "4"))
    if jobs <= 1: return [fn(x) for x in items]
    import multiprocessing as mp
    with mp.Pool(jobs) as p:
        return p.map(fn, items, chunksize=4)

def stats(levels, runs, sruns, seed=7):
    return pool_map(_level_stats, [(lv, runs, sruns, seed) for lv in levels])

def main():
    global INTRO
    INTRO = intro_levels()
    runs = int(os.environ.get("RUNS", "200")); sruns = int(os.environ.get("SRUNS", "150"))
    rows = stats(L, runs, sruns)
    digest = hashlib.sha1(open(LEVELS, "rb").read()).hexdigest()[:12]
    pc = lambda v: f"{v:.0%}"
    out = [f"# Bot playtest ({runs} runs per level for novice / average / strong, {sruns} for the searcher)", "",
           f"levels.json sha1: {digest}", "",
           "novice / average / strong know the solution and differ in stray taps and over-turns; the **searcher** does not know it "
           "and pulls the water from the wet front toward the nearest target. `count` = counting tiles: with a spare turn + exact. "
           "`jam` = share of average-bot attempts that end on a jammed counting tile (a lost attempt, but the game restarts it without taking a life).", "",
           "## Win rate per band of 20 levels", "",
           "| levels | need | moves | novice | average | strong | searcher | target (avg) | jam (avg) |", "|---|---|---|---|---|---|---|---|---|"]
    for a in range(0, len(rows), 20):
        b = rows[a:a + 20]; m = lambda k: statistics.mean(r[k] for r in b)
        out.append(f'| {b[0]["id"]}-{b[-1]["id"]} | {m("need"):.1f} | {m("moves"):.1f} | {pc(m("novice"))} | {pc(m("average"))} | {pc(m("strong"))} | '
                   f'{pc(m("searcher"))} | {pc(statistics.mean(target(r["id"]) for r in b))} | {pc(m("average_jam"))} |')
    m = lambda k: statistics.mean(r[k] for r in rows)
    out.append(f'| all | {m("need"):.1f} | {m("moves"):.1f} | {pc(m("novice"))} | {pc(m("average"))} | {pc(m("strong"))} | {pc(m("searcher"))} | '
               f'{pc(statistics.mean(target(r["id"]) for r in rows))} | {pc(m("average_jam"))} |')
    spikes = [r["id"] for r in rows if r["average"] < 0.35]
    easy = [r["id"] for r in rows if r["id"] > 10 and r["average"] > 0.97]
    off = [(r["id"], r["average"], target(r["id"])) for r in rows if r["id"] > 15 and abs(r["average"] - target(r["id"])) > 0.08]
    dis = [(r["id"], r["average"], r["searcher"]) for r in rows if abs(r["average"] - r["searcher"]) > 0.15]
    sspikes = [r["id"] for r in rows if r["searcher"] < 0.35]
    gaveup = [(r["id"], r["searcher_gaveup"]) for r in rows if r["searcher_gaveup"] > 0.3]
    out += ["", f"Average-player win rate overall: {pc(m('average'))}; searcher: {pc(m('searcher'))}",
            f"Hard spikes (average < 35%): {spikes}",
            f"Hard spikes for the searcher (< 35%): {sspikes}",
            "Searcher gives up with moves left in more than 30% of attempts (it cannot trace a way to every target: "
            "the level is hard to read, or beyond this bot's planning): " + (", ".join(f"{i} ({pc(g)})" for i, g in gaveup) or "none"),
            f"Too easy after level 10 (average > 97%): {easy}",
            "Average bot more than 8 points off its target (after level 15): "
            + (", ".join(f"{i} ({pc(a)} vs {pc(t)})" for i, a, t in off) or "none"),
            "", f"## Where the searcher disagrees with the average bot by more than 15 points ({len(dis)} levels)", "",
            "Searcher lower = the path is harder to FIND than the tap count says (few ways through, costly detours); "
            "searcher higher = there are cheaper ways than the stored solution or the level is mostly a tap count.", "",
            "| lvl | average | searcher | diff |", "|---|---|---|---|"]
    out += [f"| {i} | {pc(a)} | {pc(s)} | {(s - a) * 100:+.0f} |" for i, a, s in dis]
    out += ["", "## All levels", "",
            "| lvl | size | moves | need | mech | count | novice | average | strong | searcher | target | jam (avg) | avg moves left (avg bot) |",
            "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        cnt = f'{r["count"][0]}+{r["count"][1]}' if sum(r["count"]) else ""
        out.append(f'| {r["id"]} | {r["size"]} | {r["moves"]} | {r["need"]} | {" ".join(r["mech"])} | {cnt} | {pc(r["novice"])} | {pc(r["average"])} | '
                   f'{pc(r["strong"])} | {pc(r["searcher"])} | {pc(target(r["id"]))} | {pc(r["average_jam"])} | {r["average_left"]:.1f} |')
    out += ["", "Economy: 1-3 stars per win (by slack left), island = 51 stars (costs 2,4,5,6,7,8,9,10); 5 islands = 255 stars, then a star chest every 30 stars. "
            "Whole-player simulations: reports/bot_profiles.md (tools/bot_journey.py)."]
    path = os.environ.get("OUT") or os.path.join(ROOT, "reports/bot_playtest.md")
    notes = ""                                   # the hand-written "## Notes" at the end of the report survive a new run
    if os.path.exists(path):
        old = open(path).read()
        if "\n## Notes" in old: notes = old[old.index("\n## Notes"):]
    open(path, "w").write("\n".join(out) + "\n" + notes)
    print("\n".join(out[4:22]))
    return rows

def _calibrate_one(args):
    lv, runs = args
    rng = random.Random(lv["id"])
    want = want_rate(lv)
    lo, hi = lv["need"], lv["need"] * 3 + 10
    while lo < hi:
        mid = (lo + hi) // 2
        trial = dict(lv, moves=mid)
        lost = 0.0
        for _ in range(runs):
            a = Attempt(trial, "average", rng); st = a.run()
            lost += 0 if st == 'won' else (JAM_WEIGHT if st == 'jam' else 1)
        rate = 1 - lost / runs
        if rate >= want: hi = mid
        else: lo = mid + 1
    return lv["id"], max(lo, min_moves(lv))

def min_moves(lv):
    """the smallest budget a level may have: its taps + 2, and room for the Swift test that walks the
    solution with Board.turn (there the first tap on a fogged path tile counts as a turn)"""
    t = parse(lv['tiles']); sol, path, _, _ = info(lv)
    return lv["need"] + 2 + sum(1 for i in path if t[i][4] and not is_right(t[i], sol[i]))

def calibrate():
    """Sets each level's move budget so the average bot hits the target win rate."""
    data = load()
    first = int(os.environ.get("FROM", "1"))
    last = int(os.environ.get("TO", "100000"))
    runs = int(os.environ.get("CRUNS", "300"))
    global L, INTRO
    L = data["levels"]; INTRO = intro_levels()
    todo = [(lv, runs) for lv in data["levels"] if first <= lv["id"] <= last]
    new = dict(pool_map(_calibrate_one, todo))
    for lv in data["levels"]:
        if lv["id"] in new: lv["moves"] = new[lv["id"]]
    save(data)
    L = data["levels"]   # the report must show the levels as they are now
    print("calibrated", len(new))

if __name__ == "__main__":
    INTRO = intro_levels()
    if os.environ.get("CALIBRATE"): calibrate()
    main()
