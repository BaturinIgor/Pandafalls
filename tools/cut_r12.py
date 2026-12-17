#!/usr/bin/env python3
"""Igor's round-12 art (prompts 285-291, magenta background) -> Resources/Art.
python3 tools/cut_r12.py /mnt/project-files/red-panda   (raws in r12/; leak goes through floor3.py)"""
import os, sys
import numpy as np
from PIL import Image
N = 1024
src = os.path.join(sys.argv[1], "r12")
out = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")

def rgba(path):
    a = np.array(Image.open(path).convert("RGB").resize((N, N), Image.LANCZOS)).astype(float)
    dist = np.sqrt((255 - a[..., 0]) ** 2 + a[..., 1] ** 2 + (255 - a[..., 2]) ** 2)
    al = np.clip((dist - 110) / 80, 0, 1)
    c = a.copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > g + 30) & (b > g + 30)
    c[..., 2] = np.where(pink, g * 0.8, b); c[..., 0] = np.where(pink, np.minimum(r, g + 45), r)
    al = np.where(pink & (al < 1), al * 0.6, al)
    return np.dstack([np.clip(c, 0, 255), al * 255])

def img(a): return Image.fromarray(a.astype(np.uint8), "RGBA")

def crop_save(a, name, size=256, pad=8):
    ys, xs = np.where(a[..., 3] > 20)
    im = img(a).crop((max(0, xs.min() - pad), max(0, ys.min() - pad), min(N, xs.max() + pad), min(N, ys.max() + pad)))
    w, h = im.size; s = size / max(w, h)
    im.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS).save(os.path.join(out, name))

def tile_save(a, name, size=256):
    img(a).resize((size, size), Image.LANCZOS).save(os.path.join(out, name))

# 285 bolted frame over a tile that cannot turn
crop_save(rgba(f"{src}/ov_bolted_raw.png"), "ov_bolted.png", pad=4)
# 288 locked boss node, 290 open star chest, 291 clear ice (whole tile, interior frost stays see-through)
crop_save(rgba(f"{src}/node_boss_locked_raw.png"), "node_boss_locked.png")
crop_save(rgba(f"{src}/star_chest_open_raw.png"), "star_chest_open.png")
tile_save(rgba(f"{src}/ov_ice_raw.png"), "ov_ice_clear.png")

# 286 inlet: channel stub from the left edge into a goal; top half mirrored so every rotation matches
inl = rgba(f"{src}/ov_inlet_dry_raw.png")
inl[N // 2:] = inl[:N // 2][::-1][: N - N // 2]
# same darker, warmer bed as the dry channels (floor3.py)
rgb = inl[..., :3]; lum = rgb.mean(2, keepdims=True)
inl[..., :3] = np.clip(((rgb - lum) * 1.25 + lum) * np.array([0.78, 0.71, 0.64]), 0, 255)
tile_save(inl, "ov_inlet_dry.png")
wet = np.array(Image.open(os.path.join(out, "ch_wet_straight.png")).convert("RGBA").resize((N, N), Image.LANCZOS)).astype(float)
water = np.clip(((wet[..., 2] - wet[..., 0]) - 10) / 40, 0, 1)
# water runs up to the lip: a rounded end just before it
yy, xx = np.mgrid[0:N, 0:N]
end = 470; r = 66
inside = (xx < end) | (((xx - end) ** 2 + (yy - N / 2) ** 2) < r ** 2)
m = (water * inside * (inl[..., 3] / 255))[..., None]
w2 = inl.copy(); w2[..., :3] = wet[..., :3] * m + inl[..., :3] * (1 - m)
tile_save(w2, "ov_inlet_wet.png")

# 287 square spring: outlet points right; carry it to the tile edge with the real wet channel
sp = rgba(f"{src}/source_square_raw.png")
x0, x1 = 880, 950
f = np.clip((xx - x0) / (x1 - x0), 0, 1)[..., None]
f = f * (wet[..., 3:] / 255)
sp[..., :3] = wet[..., :3] * f + sp[..., :3] * (1 - f)
sp[..., 3:] = np.maximum(sp[..., 3:] * (1 - f), wet[..., 3:] * f) if True else sp[..., 3:]
sp[..., 3] = np.where(xx >= x0, np.maximum(sp[..., 3], wet[..., 3] * (xx >= x0)), sp[..., 3])
tile_save(sp, "source_square.png")
print("ok")
