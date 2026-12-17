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

def gold(w):
    rgb = w[..., :3]; m = np.clip(((rgb[..., 2] - rgb[..., 0]) - 10) / 40, 0, 1)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255
    g = np.clip(np.stack([255 * (0.55 + 0.5 * lum), 200 * (0.35 + 0.75 * lum), 60 * (0.2 + 1.2 * lum)], 2), 0, 255)
    o = w.copy(); o[..., :3] = rgb * (1 - m[..., None]) + g * m[..., None]
    return o

def honey(w):
    # deeper amber than the golden-level water: honey must not read as gold water
    rgb = w[..., :3]; m = np.clip(((rgb[..., 2] - rgb[..., 0]) - 10) / 40, 0, 1)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255
    g = np.clip(np.stack([255 * (0.62 + 0.42 * lum), 150 * (0.32 + 0.85 * lum), 30 * (0.2 + 1.0 * lum)], 2), 0, 255)
    o = w.copy(); o[..., :3] = rgb * (1 - m[..., None]) + g * m[..., None]
    return o

def heal(img, opens):
    """Gemini draws a rounded end-stone where each arm meets the frame, so two tiles side by side show a
    notch at the joint. Replace the outer strip of every open arm with a strip from deeper inside the same
    straight arm (cross-faded), so arms run off the edge without a cap."""
    E, F, OFF = 56, 24, 90   # strip width, cross-fade, how far inside to copy from (at N = 1024)
    rot = {"L": 0, "U": 1, "R": 2, "D": 3}   # np.rot90 turns that bring the arm to the left edge
    o = img.copy()
    for e in opens:
        k = rot[e]
        a = np.rot90(o, k).copy()
        src = a[:, OFF:OFF + E + F].copy()
        w = np.ones(E + F); w[E:] = np.linspace(1, 0, F)
        a[:, :E + F] = src * w[None, :, None] + a[:, :E + F] * (1 - w[None, :, None])
        o = np.rot90(a, -k)
    return o

def save(arr, name):
    Image.fromarray(arr.astype(np.uint8), "RGBA").resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(out, name))

# the standard band = the straight piece's band, centred
st = rgba(os.path.join(src, "ch_dry_straight.png"))
xs = np.where(st[..., 3] > 128)[1]
b = band(st[:, xs.min() + 15, 3] / 255, 0, 0)
half = (b[1] - b[0]) / 2
B = (N / 2 - half, N / 2 + half)
for k, opens in OPEN.items():
    dry_w = None
    for kind in ("dry", "wet"):
        w = heal(warp(rgba(os.path.join(src, f"ch_{kind}_{k}.png")), opens, B), opens)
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
