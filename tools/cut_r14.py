#!/usr/bin/env python3
"""Igor's round-14 art (prompts 296-298, magenta background) -> Resources/Art.
python3 tools/cut_r14.py /mnt/project-files/red-panda   (raws in r14/)
ch_cap_*: the closed channel end, cut to its last 96 px (of 256) and moved so the rounded end sits
at x=250 of a 256 tile pointing RIGHT; its left cut (x=154) is plain channel, the same width as an arm.
ov_ice_clear: translucent ice, un-mixed from the magenta behind it (no pink centre)."""
import os, sys
import numpy as np
from PIL import Image

def rgba(path, N=1024):
    """magenta key, as in cut_r13.py (copied: importing that script would re-run it)"""
    a = np.array(Image.open(path).convert("RGB").resize((N, N), Image.LANCZOS)).astype(float)
    dist = np.sqrt((255 - a[..., 0]) ** 2 + a[..., 1] ** 2 + (255 - a[..., 2]) ** 2)
    al = np.clip((dist - 110) / 80, 0, 1)
    c = a.copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > g + 30) & (b > g + 30)
    c[..., 2] = np.where(pink, g * 0.8, b); c[..., 0] = np.where(pink, np.minimum(r, g + 45), r)
    al = np.where(pink & (al < 1), al * 0.6, al)
    return np.dstack([np.clip(c, 0, 255), al * 255])
src = os.path.join(sys.argv[1], "r14")
out = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")

for k in ("dry", "wet", "gold"):
    a = rgba(f"{src}/ch_cap_{k}_raw.png")                       # 1024 RGBA
    small = np.array(Image.fromarray(a.astype(np.uint8), "RGBA").resize((256, 256), Image.LANCZOS)).astype(float)
    al = small[..., 3] > 128
    cols = np.where(al.any(0))[0]; end = cols.max()                 # rounded end
    piece = small[:, end - 95:end + 1].copy()
    piece[:, :2, 3] = np.where((piece[:, 2, 3] > 128)[:, None], 255, piece[:, :2, 3])   # crisp joint
    tile = np.zeros((256, 256, 4)); tile[:, 250 - 95:251] = piece
    Image.fromarray(tile.astype(np.uint8), "RGBA").save(os.path.join(out, f"ch_cap_{k}.png"))
    print(k, "end", end, "rows", np.where(al[:, end - 40])[0].min(), np.where(al[:, end - 40])[0].max())

# ice: magenta M=(255,0,255) behind a light ice colour; green says how much ice there is
a = np.array(Image.open(f"{src}/ov_ice_clear_raw.png").convert("RGB").resize((1024, 1024), Image.LANCZOS)).astype(float)
M = np.array([255.0, 0, 255.0])
alpha = np.clip(a[..., 1] / 235.0, 0, 1)
bg = (np.abs(a - M).sum(-1) < 60)
alpha[bg] = 0
fg = (a - (1 - alpha[..., None]) * M) / np.maximum(alpha[..., None], 1e-3)
fg = np.clip(fg, 0, 255)
fg[..., 2] = np.maximum(fg[..., 2], np.minimum(255, fg[..., 1] + 12))   # ice stays blue-white,
fg[..., 0] = np.clip(fg[..., 1] - 18, 0, 255)                          # never pink or green
img = np.dstack([fg, alpha * 255]).astype(np.uint8)
Image.fromarray(img, "RGBA").resize((256, 256), Image.LANCZOS).save(os.path.join(out, "ov_ice_clear.png"))
print("ice centre alpha", round(float(alpha[512, 512]), 2), "rim", round(float(alpha[512, 60]), 2))
