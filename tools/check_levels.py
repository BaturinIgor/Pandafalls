#!/usr/bin/env python3
"""Checks every level in levels.json the way the Swift tests do (LevelsTests), plus the rules of
round 17. It has its own small copy of the engine (Core/Board.swift, Levels.swift, GameSession.fixOne)
on purpose: the generator and the bots share tools/bot_playtest.py, this file must not.

For every level:
  - tiles and sol have w*h cells, every code parses, the board is at most 7x8, ids run 1..N;
  - it does not start solved, it has a goal, at most 3 goal kinds (the goal bar has three sockets);
  - testEveryLevelIsSolvable: every path tile is turned with turn() until it is right; then the level is
    solved and the turns fit in `moves` (so a counting tile needs N >= its turns);
  - `need` <= moves, and `need` is exactly the taps that walk takes (fog reveals aside);
  - testFixOneAlwaysWins: the "turn" booster over and over ends in a win;
  - testCountingTilesAreFair: N is 1..3, no counting tile under ice or fog, not fixed, never a gate, leak,
    cross or dead end; it is a path tile that needs k >= 1 turns and N is k or k + 1; nothing starts jammed;
  - `mech` names exactly the mechanics on the board;
  - no decoy can spoil the solved level in any rotation (levels after 120; older ones are reported only);
  - the first two levels of the counting tile are clean: no other mechanic, one counting tile, N = k + 1;
  - levels 1-120: tiles and sol are frozen (sha1 below), only their move budgets may differ.
Exit code 1 if anything fails.   python3 tools/check_levels.py [path/to/levels.json]"""
import json, os, sys, hashlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = {'s': (3, 1), 'L': (3, 1), 'h': (3, 1), 'g': (), 'c': (3, 2), 't': (3, 1, 2), 'x': (0, 1, 2, 3), 'e': (3,),
        'S': (3,), 'H': (3,), 'P': (0, 1, 2, 3), 'G': (0, 1, 2, 3), 'M': (0, 1, 2, 3), 'Q': (0, 1, 2, 3), 'R': ()}
DY = (-1, 0, 1, 0); DX = (0, 1, 0, -1)
CAN_TURN = set('sctxeLgh')
EXPECT = 300
FROZEN = 120
FROZEN_SHA = "473651ea974086f7d26d064785a087558c8c7fd3"   # tiles + sol + mech + need of levels 1..FROZEN (see frozen_sha)

class Tile:
    __slots__ = ("kind", "rot", "fixed", "ice", "fog", "counted", "count", "raw_count")
    def __init__(self, code):
        k = code[0]
        if k not in BASE: raise ValueError(code)
        body, sep, cnt = code[1:].partition('^')
        if not set(body) <= set("0123!*?"): raise ValueError(code)
        self.kind = k
        self.rot = int(''.join(c for c in body if c.isdigit()) or 0)
        self.fixed = '!' in body; self.ice = body.count('*'); self.fog = '?' in body
        self.counted = False; self.count = 0
        if sep and k in CAN_TURN and k not in 'ghL':
            self.counted = True; self.count = max(0, int(''.join(c for c in cnt if c.isdigit()) or 0))
        self.raw_count = sep != ''
    def openings(self, r=None):
        r = self.rot if r is None else r
        return frozenset((d + r) % 4 for d in BASE[self.kind])
    @property
    def settable(self): return self.kind in CAN_TURN and not self.fixed
    @property
    def turnable(self): return self.settable and not (self.counted and self.count == 0)
    def copy(self):
        t = Tile.__new__(Tile)
        for a in Tile.__slots__: setattr(t, a, getattr(self, a))
        return t

class Board:
    def __init__(self, w, h, tiles): self.w, self.h, self.t = w, h, tiles
    def copy(self): return Board(self.w, self.h, [x.copy() for x in self.t])
    def _spread(self, src):
        wet = set(src); reached = set(); leaking = set(); order = {s: 0 for s in src}; q = list(src); i = 0
        while i < len(q):
            c = q[i]; i += 1; t = self.t[c]
            if t.kind in 'PGQ': continue
            for d in t.openings():
                y, x = c // self.w + DY[d], c % self.w + DX[d]
                if not (0 <= y < self.h and 0 <= x < self.w): continue
                n = y * self.w + x
                if n in order: continue
                nt = self.t[n]
                if (d + 2) % 4 not in nt.openings(): continue
                order[n] = order[c] + 1
                if nt.kind in 'PGQ': reached.add(n)
                elif nt.kind == 'M': reached.add(n); wet.add(n); q.append(n)
                elif nt.kind == 'L': wet.add(n); leaking.add(n)
                elif nt.kind in 'SH': continue
                else: wet.add(n); q.append(n)
        return wet, reached, leaking
    def flow(self):
        ww, wr, wl = self._spread([i for i, x in enumerate(self.t) if x.kind == 'S'])
        hw, hr, hl = self._spread([i for i, x in enumerate(self.t) if x.kind == 'H'])
        filled = set(); spoiled = set()
        for c in wr | hr:
            good = (c in hr and c not in wr) if self.t[c].kind == 'Q' else (c in wr and c not in hr)
            (filled if good else spoiled).add(c)
        return {"wet": ww | hw, "filled": filled, "leaking": wl | hl, "mixed": ww & hw, "spoiled": spoiled}
    def solved(self):
        f = self.flow()
        goals = {i for i, x in enumerate(self.t) if x.kind in 'PGQM'}
        return goals == f["filled"] and not f["leaking"] and not f["mixed"] and not f["spoiled"]
    def turn(self, c):
        """Board.turn: a tap"""
        t = self.t[c]
        if not t.turnable: return False
        if t.fog: t.fog = False; return False
        if t.ice > 0: t.ice -= 1; return False
        if t.kind in 'gh': t.kind = 'h' if t.kind == 'g' else 'g'; return False
        t.rot = (t.rot + 1) % 4
        if t.counted: t.count -= 1
        return True
    def turn_free(self, c):
        t = self.t[c]
        if not t.settable or t.kind in 'gh': return False
        t.rot = (t.rot + 1) % 4; return True

class Level:
    def __init__(self, d):
        self.d = d; self.id = d["id"]; self.w, self.h = d["w"], d["h"]
        self.codes = [c for row in d["tiles"] for c in row.split()]
        self.sol = [int(v) for row in d["sol"] for v in row.split()]
    def board(self): return Board(self.w, self.h, [Tile(c) for c in self.codes])
    def is_right(self, b, c):
        t = b.t[c]
        if t.kind in 'gh': return t.kind == 'h'
        return t.openings() == t.openings(self.sol[c])
    def path_cells(self, b):
        s = b.copy()
        for c, t in enumerate(b.t):
            if t.settable:
                if t.kind in 'gh': s.t[c].kind = 'h'
                else: s.t[c].rot = self.sol[c]
        wet = s.flow()["wet"]
        return [c for c, t in enumerate(b.t) if (c in wet or t.kind == 'L') and t.settable]
    def jammed(self, b):
        for c in self.path_cells(b):
            t = b.t[c]
            if not t.counted or self.is_right(b, c): continue
            want = t.openings(self.sol[c])
            if not any(t.openings(t.rot + j) == want for j in range(1, t.count + 1)): return c
        return None
    def fix_one(self, b):
        """GameSession.fixOne without a hint: the jammed tile first, else the first wrong path tile"""
        wrong = [c for c in self.path_cells(b) if not self.is_right(b, c)]
        if not wrong: return False
        j = self.jammed(b)
        c = j if j in wrong else wrong[0]
        b.t[c].ice = 0; b.t[c].fog = False
        if b.t[c].kind in 'gh': b.turn(c)
        else:
            n = 0
            while not self.is_right(b, c) and n < 4: b.turn_free(c); n += 1
        return True

def frozen_sha(levels):
    blob = json.dumps([[lv["id"], lv["w"], lv["h"], lv["tiles"], lv["sol"], lv["mech"], lv["need"]] for lv in levels if lv["id"] <= FROZEN],
                      separators=(",", ":"))
    return hashlib.sha1(blob.encode()).hexdigest()

def check_level(d, first_count):
    """returns (errors, warnings) for one level"""
    err = []; warn = []
    n = d["id"]
    def bad(msg): err.append(f"level {n}: {msg}")
    try:
        lv = Level(d); b = lv.board()
    except Exception as e:
        return [f"level {n}: cannot parse ({e})"], []
    if len(b.t) != lv.w * lv.h or len(lv.sol) != lv.w * lv.h or any(len(r.split()) != lv.w for r in d["tiles"]) or len(d["tiles"]) != lv.h:
        return [f"level {n}: size"], []
    if lv.w > 7 or lv.h > 8: bad(f"board {lv.w}x{lv.h} is larger than 7x8")
    if b.solved(): bad("starts solved")
    kinds = {t.kind for t in b.t if t.kind in 'PGQM'}
    if not kinds: bad("has no goal")
    if len(kinds) > 3: bad(f"{len(kinds)} goal kinds")
    # --- testEveryLevelIsSolvable
    path = lv.path_cells(b)
    turns = 0; reveals = 0; per_tile = {}
    for c in path:
        g = 0; k = 0
        while not lv.is_right(b, c) and g < 8:
            if b.t[c].fog: reveals += 1
            elif b.t[c].ice == 0 and b.t[c].kind not in 'gh': k += 1
            b.turn(c); turns += 1; g += 1
        per_tile[c] = k
    if not b.solved(): bad("the solution does not solve it")
    if turns > d["moves"]: bad(f"needs {turns} > {d['moves']} moves")
    if d["need"] > d["moves"]: bad(f"need {d['need']} > moves {d['moves']}")
    if turns - reveals != d["need"]: bad(f"need says {d['need']}, the solution takes {turns - reveals} taps")
    # --- testFixOneAlwaysWins
    b2 = lv.board(); steps = 0
    while not b2.solved() and steps < 200 and lv.fix_one(b2): steps += 1
    if not b2.solved(): bad("the turn booster does not finish it")
    # --- counting tiles
    b0 = lv.board(); cnt = 0; spare = 0
    for c, t in enumerate(b0.t):
        if t.raw_count and not t.counted: bad(f"cell {c}: ^N on a tile that cannot count ({lv.codes[c]})")
        if not t.counted: continue
        cnt += 1
        code = lv.codes[c]
        if t.kind not in 'sct': bad(f"cell {c}: counting tile of kind {t.kind}")
        if t.ice or t.fog or t.fixed: bad(f"cell {c}: counting tile under ice / fog / lock ({code})")
        if not 1 <= t.count <= 3: bad(f"cell {c}: count {t.count}")
        if c not in path: bad(f"cell {c}: counting tile off the path"); continue
        k = per_tile[c]
        if k < 1: bad(f"cell {c}: counting tile that needs no turn")
        if t.count < k: bad(f"cell {c}: {t.count} turns for a tile that needs {k}")
        if t.count > k + 1: bad(f"cell {c}: {t.count} turns for a tile that needs {k} (more than one spare)")
        if t.count == k + 1: spare += 1
    if lv.jammed(b0) is not None: bad("starts jammed")
    # --- mech tags
    has = {"ice": any(t.ice for t in b0.t), "fog": any(t.fog for t in b0.t), "leak": any(t.kind == 'L' for t in b0.t),
           "gate": any(t.kind in 'gh' for t in b0.t), "mill": any(t.kind == 'M' for t in b0.t),
           "honey": any(t.kind in 'HQ' for t in b0.t), "count": cnt > 0}
    mech = d.get("mech", [])
    for m, on in has.items():
        if on != (m in mech):
            # old levels: "ice" is only named when a path tile carries it; bluff ice alone is not announced
            (warn if (m == "ice" and n <= 200) else err).append(f"level {n}: mech {'lacks' if on else 'names'} {m}")
    for m in mech:
        if m not in has: bad(f"unknown mech {m}")
    if first_count and n in (first_count, first_count + 1):
        if mech != ["count"]: bad(f"the counting intro must be clean, mech = {mech}")
        if cnt != 1 or spare != 1: bad(f"the counting intro needs one counting tile with one spare turn ({cnt} tiles, {spare} spare)")
        if (lv.w, lv.h) != (5, 6): warn.append(f"level {n}: counting intro is {lv.w}x{lv.h}, not 5x6")
    # --- decoys: no rotation of one decoy may spoil the solved level
    s = lv.board()
    for c in path:
        if s.t[c].kind in 'gh': s.t[c].kind = 'h'
        else: s.t[c].rot = lv.sol[c]
    wet = s.flow()["wet"]
    if not s.solved():
        (err if n > FROZEN else warn).append(f"level {n}: solved path, decoys as they start: not solved")
    else:
        off = []
        for c, t in enumerate(s.t):
            if c in wet or t.kind not in 'sctxe' or t.fixed: continue
            keep = t.rot
            for r in range(4):
                t.rot = r
                if not s.solved(): off.append(c); break
            t.rot = keep
        if off: (err if n > FROZEN else warn).append(f"level {n}: decoys {off} can spoil the solved level")
    return err, warn

def main():
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "PandaFalls/Resources/levels.json")
    data = json.load(open(path)); levels = data["levels"]
    err = []; warn = []
    if data.get("version") != 1: err.append("version is not 1")
    if [lv["id"] for lv in levels] != list(range(1, len(levels) + 1)): err.append("ids are not 1..N in order")
    if len(levels) != EXPECT: err.append(f"{len(levels)} levels, expected {EXPECT}")
    first_count = min((lv["id"] for lv in levels if "count" in lv.get("mech", [])), default=None)
    if first_count != 121: err.append(f"the counting tile first appears on level {first_count}, expected 121")
    for lv in levels:
        e, w = check_level(lv, first_count)
        err += e; warn += w
    sha = frozen_sha(levels)
    if sha != FROZEN_SHA: err.append(f"levels 1-{FROZEN}: tiles / sol / mech / need changed (sha1 {sha}, frozen {FROZEN_SHA})")
    counted = [lv["id"] for lv in levels if "count" in lv.get("mech", [])]
    for w in warn: print("warning:", w)
    for e in err: print("FAIL:", e)
    print(f"{len(levels)} levels checked, {len(counted)} with counting tiles, {len(err)} failures, {len(warn)} warnings")
    sys.exit(1 if err else 0)

if __name__ == "__main__":
    main()
