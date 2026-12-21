#!/usr/bin/env python3
"""Art QA: every channel piece, in every rotation, must meet its neighbours cleanly.
For each open edge: the opaque band must match the reference band (same rows), have no transparent
gap inside it (a notch / end-stone), and its edge pixels must match the facing edge of every other
piece in colour. Fails with a list. Usage: python3 tools/check_seams.py"""
import os, sys, itertools
import numpy as np
from PIL import Image

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "PandaFalls", "Resources", "Art")
OPEN = {"straight": "LR", "corner": "LD", "t": "LRD", "cross": "LRUD", "end": "L", "leak": "LR", "gate": "LR", "gateup": "LR"}
ROT = {"L": "U", "U": "R", "R": "D", "D": "L"}   # clockwise 90
bad = []

def edge(a, e, depth=1):
    """pixels along edge e (as a 1-D run, read in a fixed direction), `depth` px inside"""
    d = depth
    return {"L": a[:, d], "R": a[:, -1 - d], "U": a[d, :], "D": a[-1 - d, :]}[e]

for state in ("dry", "wet", "gold", "honey"):
    pieces = {}
    for k, opens in OPEN.items():
        p = os.path.join(ART, f"ch_{state}_{k}.png")
        if not os.path.exists(p): continue
        a = np.array(Image.open(p).convert("RGBA")).astype(float)
        for r in range(4):
            o = opens
            for _ in range(r): o = "".join(ROT[c] for c in o)
            pieces[(k, r)] = (np.rot90(a, -r), o)
    ref = None
    for (k, r), (a, o) in pieces.items():
        for e in o:
            for depth in (1, 4, 8):
                al = edge(a[..., 3], e, depth) > 128
                idx = np.where(al)[0]
                if len(idx) == 0:
                    bad.append(f"{state} {k} r{r} edge {e}: arm does not reach the edge ({depth}px in)"); break
                lo, hi = idx.min(), idx.max()
                if (hi - lo + 1) - al[lo:hi + 1].sum() > 0:
                    bad.append(f"{state} {k} r{r} edge {e}: gap inside the band {depth}px in (notch)"); break
                if ref is None: ref = (lo, hi)
                if abs(lo - ref[0]) > 2 or abs(hi - ref[1]) > 2:
                    bad.append(f"{state} {k} r{r} edge {e}: band {lo}-{hi} vs {ref[0]}-{ref[1]}"); break
    # colour match across a joint: right edge of A against left edge of B (and down/up)
    opp = {"R": "L", "D": "U"}
    worst = (0, "")
    for (ka, ra), (a, oa) in pieces.items():
        for (kb, rb), (b, ob) in pieces.items():
            for e, f in opp.items():
                # a closed gate holds the water back on one side by design: not a seam
                if e in oa and f in ob and "gate" not in (ka, kb):
                    x, y = edge(a, e, 0), edge(b, f, 0)
                    m = (x[:, 3] > 200) & (y[:, 3] > 200)
                    if m.sum() < 10: continue
                    diff = np.abs(x[m, :3] - y[m, :3]).mean()
                    if diff > worst[0]: worst = (diff, f"{ka} r{ra} {e} | {kb} r{rb} {f}")
    if worst[0] > 38:
        bad.append(f"{state}: colour jump {worst[0]:.0f} at {worst[1]}")
    print(f"{state}: {len(pieces)} piece rotations, worst joint colour diff {worst[0]:.0f} ({worst[1]})")

# Rounded ends (ch_cap_*, BoardView CapCut): the end starts at 0.72 of the tile on the RIGHT arm and
# the arm under it is cut from 0.75 (8 px of overlap). Leak and gate arms carry ends too.
# 1) every piece with an arm there must be plain straight channel in the cut box (no bend cut away);
# 2) the end must continue the straight piece without a colour jump at the joint.
X0, Y0, Y1 = int(256 * 0.72), int(256 * 0.31), int(256 * 0.69) + 1
for state in ("dry", "wet", "gold", "honey"):
    cp = os.path.join(ART, f"ch_cap_{state}.png")
    st = os.path.join(ART, f"ch_{state}_straight.png")
    if not (os.path.exists(cp) and os.path.exists(st)):
        if state != "honey": bad.append(f"{state}: missing ch_cap_{state}.png"); continue
        continue
    cap = np.array(Image.open(cp).convert("RGBA")).astype(float)
    s_ = np.array(Image.open(st).convert("RGBA")).astype(float)
    for k, opens in OPEN.items():
        p = os.path.join(ART, f"ch_{state}_{k}.png")
        if not os.path.exists(p): continue
        a = np.array(Image.open(p).convert("RGBA")).astype(float)
        for r in range(4):
            o = opens
            for _ in range(r): o = "".join(ROT[c] for c in o)
            if "R" not in o: continue
            b = np.rot90(a, -r)
            box_a, box_s = b[Y0:Y1, X0:, 3] > 128, s_[Y0:Y1, X0:, 3] > 128
            if (box_a != box_s).sum() > 40:
                bad.append(f"{state} {k} r{r}: the end's cut box is not plain straight channel ({(box_a != box_s).sum()} px)")
            outside = b[:, X0:, 3] > 128
            outside[Y0:Y1] = False
            if outside.sum() > 40:
                bad.append(f"{state} {k} r{r}: channel outside the cut box would show past the end ({outside.sum()} px)")
    # the 8 px where the end lies over the uncut arm (0.72 … 0.75) must be the very same pixels
    over = np.abs(cap[:, X0:X0 + 8] - s_[:, X0:X0 + 8]).max()
    if over > 0: bad.append(f"{state}: the end differs from the arm in the overlap (max {over:.0f})")
    m = (cap[:, X0 + 2, 3] > 200) & (s_[:, X0 + 2, 3] > 200)
    jd = np.abs(cap[m, X0 + 2, :3] - s_[m, X0 + 2, :3]).mean() if m.sum() else 999
    prof = [np.abs(cap[m2, x, :3] - cap[m2, x + 1, :3]).mean()
            for x in range(X0 + 2, 250) for m2 in [(cap[:, x, 3] > 200) & (cap[:, x + 1, 3] > 200)] if m2.sum() > 10]
    step = max(prof) if prof else 0
    print(f"{state}: end joint diff {jd:.1f}, worst column step inside the end {step:.1f}")
    if jd > 4: bad.append(f"{state}: rounded end does not continue the straight piece (diff {jd:.0f})")
    if step > 30: bad.append(f"{state}: a hard step inside the rounded end ({step:.0f})")

if bad:
    print("SEAM PROBLEMS:\n" + "\n".join(sorted(set(bad))[:60]))
    sys.exit(1)
print("seams ok")
