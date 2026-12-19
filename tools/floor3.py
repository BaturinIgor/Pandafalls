#!/usr/bin/env python3
"""Igor's channel-only pieces on magenta (red-panda/floor/ch_{dry,wet}_<kind>.png) + seamless floor.png
-> Resources/Art/ch_{dry,wet,gold}_<kind>.png (transparent), ch_{water,goldwater}_<kind>.png (glint masks),
floor_paving.png, and a transparent floor_plain.png.
Each piece is warped (separable, piecewise linear) so every open arm reaches the tile edge and every
arm's band sits exactly on the same centred band, so channels meet cleanly between tiles.
Usage: python3 tools/floor3.py /mnt/project-files/red-panda   (run AFTER cut_art.py and tiles2.py)"""
import sys, os
import numpy as np
from PIL import Image

N = 1024; SIZE = 256   # ~1:1 with the largest on-screen tile (Pro Max 3x)
OPEN = {"straight": "LR", "corner": "LD", "t": "LRD", "cross": "LRUD", "end": "L", "leak": "LR", "gate": "LR", "gateup": "LR"}
src = os.path.join(sys.argv[1], "floor")
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "PandaFalls", "Resources", "Art")

def rgba(path):
    a = np.array(Image.open(path).convert("RGB").resize((N, N), Image.LANCZOS)).astype(float)
    dist = np.sqrt((255 - a[..., 0]) ** 2 + a[..., 1] ** 2 + (255 - a[..., 2]) ** 2)
    al = np.clip((dist - 110) / 80, 0, 1)
    # despill: any pinkish pixel (red and blue both well above green) loses its magenta cast
    c = a.copy()
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > g + 30) & (b > g + 30)
    c[..., 2] = np.where(pink, g * 0.8, b)
    c[..., 0] = np.where(pink, np.minimum(r, g + 45), r)
    al = np.where(pink & (al < 1), al * 0.6, al)
    return np.dstack([np.clip(c, 0, 255), al * 255])

def band(al, axis_line, along):
    """on/off run of alpha along a line; returns (start, end) of the longest opaque run."""
    on = al > 0.5
    idx = np.where(on)[0]
    if len(idx) == 0: return None
    return idx.min(), idx.max()

def knots(m, open_lo, open_hi, B):
    """m = list of measured (lo, hi) arm bands on this axis; returns (src, dst) knots for np.interp."""
    s, d = [0.0], [0.0]
    if open_lo is not None: s, d = [float(open_lo)], [0.0]
    if m:
        lo = np.mean([x[0] for x in m]); hi = np.mean([x[1] for x in m])
        s += [lo, hi]; d += [B[0], B[1]]
    if open_hi is not None: s.append(float(open_hi)); d.append(N - 1.0)
    else: s.append(N - 1.0); d.append(N - 1.0)
    order = np.argsort(s); s = np.array(s)[order]; d = np.array(d)[order]
    return s, d

def warp(img, opens, B):
    al = img[..., 3] / 255
    ys, xs = np.where(al > 0.5)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    hb, vb = [], []   # horizontal arms give a y band; vertical arms an x band
    if "L" in opens: hb.append(band(al[:, x0 + 15], 0, 0))
    if "R" in opens: hb.append(band(al[:, x1 - 15], 0, 0))
    if "U" in opens: vb.append(band(al[y0 + 15, :], 0, 0))
    if "D" in opens: vb.append(band(al[y1 - 15, :], 0, 0))
    sx, dx = knots([b for b in vb if b], x0 if "L" in opens else None, x1 if "R" in opens else None, B)
    sy, dy = knots([b for b in hb if b], y0 if "U" in opens else None, y1 if "D" in opens else None, B)
    # inverse maps: for each output coord, where to sample
    gx = np.interp(np.arange(N), dx, sx); gy = np.interp(np.arange(N), dy, sy)
    xi = np.clip(np.round(gx).astype(int), 0, N - 1); yi = np.clip(np.round(gy).astype(int), 0, N - 1)
    return img[yi][:, xi]

def water_mask(rgb):
    # blue water -> 1; also the grey-teal shadow pixels at the water's edge (G>R, B a bit over R),
    # which the old B-R>10 mask left behind as cyan specks in gold/honey water
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    blue = np.clip(((b - r) - 4) / 14, 0, 1)
    teal = np.clip((b - r + 3) / 6, 0, 1) * (g >= r)
    return np.maximum(blue, teal)

def gold(w):
    rgb = w[..., :3]; m = water_mask(rgb)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255
    g = np.clip(np.stack([255 * (0.55 + 0.5 * lum), 200 * (0.35 + 0.75 * lum), 60 * (0.2 + 1.2 * lum)], 2), 0, 255)
    o = w.copy(); o[..., :3] = rgb * (1 - m[..., None]) + g * m[..., None]
    return o

def honey(w):
    # deeper amber than the golden-level water: honey must not read as gold water
    rgb = w[..., :3]; m = water_mask(rgb)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255
    g = np.clip(np.stack([255 * (0.62 + 0.42 * lum), 150 * (0.32 + 0.85 * lum), 30 * (0.2 + 1.0 * lum)], 2), 0, 255)
    o = w.copy(); o[..., :3] = rgb * (1 - m[..., None]) + g * m[..., None]
    return o

ARM, FADE, SRC = 300, 60, 362   # at N = 1024: arm length taken from the straight piece, cross-fade, where

def arm_strip(straight):
    """the one arm every piece uses: a stretch of the straight piece's middle, ARM + FADE wide"""
    s = straight[:, SRC:SRC + ARM + FADE].copy()
    # mirror the top half onto the bottom: the game turns pieces by 90/180 degrees, so the two banks
    # must look alike or a turned piece would meet its neighbour bank-to-other-bank
    h = s.shape[0] // 2
    s[h:] = s[:h][::-1]
    return s

def unify(img, opens, S):
    """Every open arm becomes the same strip S (mirrored, never rotated, so banks keep their light side),
    so any two arms that meet at a tile edge show the very same pixels on both sides: no step, no notch,
    no change of stone pattern at the joint. The piece's own centre (curve, hub, gate) is kept and
    cross-faded into the strip."""
    o = img.copy()
    w = np.ones(ARM + FADE); w[ARM:] = np.linspace(1, 0, FADE)
    w = w[None, :, None]
    def paste_left(a, strip):
        a[:, :ARM + FADE] = strip * w + a[:, :ARM + FADE] * (1 - w)
        return a
    for e in opens:
        if e == "L":
            o = paste_left(o, S)
        elif e == "R":
            o = np.fliplr(paste_left(np.fliplr(o).copy(), S))
        elif e == "U":
            o = np.transpose(paste_left(np.transpose(o, (1, 0, 2)).copy(), S), (1, 0, 2))
        elif e == "D":
            o = np.flipud(np.transpose(paste_left(np.transpose(np.flipud(o), (1, 0, 2)).copy(), S), (1, 0, 2)))
    return np.ascontiguousarray(o)

def save(arr, name):
    Image.fromarray(arr.astype(np.uint8), "RGBA").resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(out, name))

# the standard band = the straight piece's band, centred
st = rgba(os.path.join(src, "ch_dry_straight.png"))
xs = np.where(st[..., 3] > 128)[1]
b = band(st[:, xs.min() + 15, 3] / 255, 0, 0)
half = (b[1] - b[0]) / 2
B = (N / 2 - half, N / 2 + half)
STRIP = {kind: arm_strip(warp(rgba(os.path.join(src, f"ch_{kind}_straight.png")), "LR", B)) for kind in ("dry", "wet")}
for k, opens in OPEN.items():
    dry_w = None
    for kind in ("dry", "wet"):
        w = unify(warp(rgba(os.path.join(src, f"ch_{kind}_{k}.png")), opens, B), opens, STRIP[kind])
        if kind == "dry":
            # the dry bed reads as a darker, warmer groove against the sandstone floor
            rgb = w[..., :3].astype(float)
            lum = rgb.mean(2, keepdims=True)
            rgb = (rgb - lum) * 1.25 + lum          # a little more colour
            rgb = rgb * np.array([0.78, 0.71, 0.64]) # darker, warm brown
            w = np.dstack([np.clip(rgb, 0, 255), w[..., 3]])
            dry_w = w
        else:
            # the same stone banks as the dry piece, only the bed fills with water: no change of
            # material when the water arrives
            rgb = w[..., :3]
            m = np.clip(((rgb[..., 2] - rgb[..., 0]) - 10) / 40, 0, 1)[..., None]
            w = np.dstack([rgb * m + dry_w[..., :3] * (1 - m), np.maximum(w[..., 3], dry_w[..., 3])])
        save(w, f"ch_{kind}_{k}.png")
        if kind == "wet":
            g = gold(w); save(g, f"ch_gold_{k}.png")
            h = honey(w); save(h, f"ch_honey_{k}.png")
            for name, img in (("water", w), ("goldwater", g), ("honeywater", h)):
                rgb = img[..., :3]
                m = np.clip(((rgb[..., 0] - rgb[..., 2]) - 120) / 50, 0, 1) if name in ("goldwater", "honeywater") else np.clip(((rgb[..., 2] - rgb[..., 0]) - 10) / 40, 0, 1)
                m = m * img[..., 3] / 255
                save(np.dstack([np.clip(rgb + 40, 0, 255), m * 255]), f"ch_{name}_{k}.png")
Image.open(os.path.join(src, "floor.png")).convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(out, "floor_paving.png"))
Image.new("RGBA", (8, 8), (0, 0, 0, 0)).save(os.path.join(out, "floor_plain.png"))
print("ok band", B)
