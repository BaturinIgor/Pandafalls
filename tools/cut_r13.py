#!/usr/bin/env python3
"""Igor's round-13 art (prompts 292-295, magenta background) -> Resources/Art.
python3 tools/cut_r13.py /mnt/project-files/red-panda   (raws in r13/)"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
N = 1024
src = os.path.join(sys.argv[1], "r13")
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

def save(a, name, size=256):
    Image.fromarray(a.astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS).save(os.path.join(out, name))

def channel(name):
    return np.array(Image.open(os.path.join(out, name)).convert("RGBA").resize((N, N), Image.LANCZOS)).astype(float)

xx = np.mgrid[0:N, 0:N][1]

def spring(raw, chan, name):
    """outlet points right; the last stretch becomes the real channel so the joint matches exactly"""
    sp, ch = rgba(raw), channel(chan)
    f = (np.clip((xx - 880) / 70, 0, 1) * (ch[..., 3] / 255))[..., None]
    sp[..., :3] = ch[..., :3] * f + sp[..., :3] * (1 - f)
    sp[..., 3] = np.where(xx >= 880, np.maximum(sp[..., 3] * (1 - f[..., 0]), ch[..., 3] * f[..., 0]), sp[..., 3])
    save(sp, name)

save(rgba(f"{src}/ov_bolted_v2_raw.png"), "ov_bolted_v2.png")
save(rgba(f"{src}/ov_ice_slab_1_raw.png"), "ov_ice_slab_1.png")
if os.path.exists(f"{src}/ov_ice_slab_2_raw.png"):
    save(rgba(f"{src}/ov_ice_slab_2_raw.png"), "ov_ice_slab_2.png")
spring(f"{src}/source_round_raw.png", "ch_wet_straight.png", "source_round.png")
spring(f"{src}/source_round_gold_raw.png", "ch_gold_straight.png", "source_round_gold.png")
if os.path.exists(f"{src}/ov_pond_gold_raw.png"):
    a = rgba(f"{src}/ov_pond_gold_raw.png"); save(a, "ov_pond_gold.png")
print("ok")
