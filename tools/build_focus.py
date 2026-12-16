#!/usr/bin/env python3
"""Precompute the build-cinema focus rectangles (what changes between two island pictures),
so the game never diffs 756x1344 JPGs on the main thread when the player taps «Build».
Same rule as ChangeFinder.rect in UI/BuildCinema.swift. Writes PandaFalls/Resources/build_focus.json.
Run after cut_art.py whenever island art changes."""
import json, os
import numpy as np
from PIL import Image

ART = os.path.join(os.path.dirname(__file__), '..', 'PandaFalls', 'Resources', 'Art')
W, H = 54, 96

def px(name):
    for ext in ('.jpg', '.png'):
        p = os.path.join(ART, name + ext)
        if os.path.exists(p):
            return np.array(Image.open(p).convert('RGB').resize((W, H), Image.BILINEAR)).astype(int)
    return None

def rect(a, b):
    pa, pb = px(a), px(b)
    if pa is None or pb is None:
        return None
    d = np.abs(pa - pb).sum(2) > 90
    n = int(d.sum())
    if not (6 < n < W * H * 6 // 10):
        return None
    ys, xs = np.where(d)
    x0, x1, y0, y1 = xs.min() / W, (xs.max() + 1) / W, ys.min() / H, (ys.max() + 1) / H
    x0, y0, x1, y1 = max(0, x0 - .04), max(0, y0 - .03), min(1, x1 + .04), min(1, y1 + .03)
    return [round(x0, 4), round(y0, 4), round(x1 - x0, 4), round(y1 - y0, 4)]

def name(i, s):
    return f'island_{i}_base' if s == 0 else f'island_{i}_step{s}'

out = {}
for i in range(1, 6):
    for s in range(0, 8):
        r = rect(name(i, s), name(i, s + 1))
        if r:
            out[name(i, s) + '|' + name(i, s + 1)] = r
p = os.path.join(ART, '..', 'build_focus.json')
json.dump(out, open(p, 'w'), indent=0, sort_keys=True)
print(len(out), 'rects ->', os.path.normpath(p))
