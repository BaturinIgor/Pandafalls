#!/usr/bin/env python3
"""Cut Igor's seamless floor tiles (red-panda/tiles2/t2_{dry,wet}_<kind>.png) into
Resources/Art/ch_{dry,wet,gold}_<kind>.png and floor_plain.png.

- each tile is the opaque paved square inside the magenta margin: cropped to where
  rows/columns are almost fully non-magenta, inset a few px, resized to SIZE;
- gold: the water pixels (where wet differs from dry) are re-hued to liquid gold;
- floor_plain: the paving above the channel of the straight tile, mirrored down.
Usage: python3 tools/tiles2.py /mnt/project-files/red-panda  (run AFTER cut_art.py: it overwrites the old ch_* sprites)
"""
import sys, os
import numpy as np
from PIL import Image

SIZE = 384
KINDS = ["straight", "corner", "t", "cross", "end", "leak", "gate", "gateup"]
src = os.path.join(sys.argv[1], "tiles2")
out = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")

def square(path):
    a = np.array(Image.open(path).convert("RGB")).astype(int)
    mag = (a[:, :, 0] > 190) & (a[:, :, 1] < 90) & (a[:, :, 2] > 190)
    cols = np.where((~mag).mean(0) > 0.85)[0]
    rows = np.where((~mag).mean(1) > 0.85)[0]
    x0, x1, y0, y1 = cols.min(), cols.max(), rows.min(), rows.max()
    s = min(x1 - x0, y1 - y0)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    h = s // 2 - 6
    im = Image.open(path).convert("RGB").crop((cx - h, cy - h, cx + h, cy + h))
    return im.resize((SIZE, SIZE), Image.LANCZOS)

def gold(dry, wet):
    d = np.array(dry).astype(float); w = np.array(wet).astype(float)
    diff = np.abs(w - d).sum(2)
    blue = (w[:, :, 2] > w[:, :, 0] + 25)
    m = np.clip((diff - 40) / 60, 0, 1) * blue
    lum = (0.3 * w[:, :, 0] + 0.59 * w[:, :, 1] + 0.11 * w[:, :, 2]) / 255
    g = np.stack([255 * (0.55 + 0.5 * lum), 200 * (0.35 + 0.75 * lum), 60 * (0.2 + 1.2 * lum)], 2)
    g = np.clip(g, 0, 255)
    o = w * (1 - m[..., None]) + g * m[..., None]
    return Image.fromarray(o.astype(np.uint8))

for k in KINDS:
    dry = square(os.path.join(src, f"t2_dry_{k}.png"))
    wet = square(os.path.join(src, f"t2_wet_{k}.png"))
    dry.save(os.path.join(out, f"ch_dry_{k}.png"))
    wet.save(os.path.join(out, f"ch_wet_{k}.png"))
    gp = os.path.join(src, f"t2_gold_{k}.png")
    g = square(gp) if os.path.exists(gp) else gold(dry, wet)   # Igor's Gemini gold tiles win
    g.save(os.path.join(out, f"ch_gold_{k}.png"))
    # water-only layers (alpha = where the water is): a soft glint travels along the path in code
    for name, img in (("water", wet), ("goldwater", g)):
        d = np.array(dry).astype(float); w = np.array(img).astype(float)
        # by colour only (Gemini shifts the stones a little between dry and wet versions)
        if name == "goldwater":
            m = np.clip(((w[:, :, 0] - w[:, :, 2]) - 120) / 50, 0, 1)
        else:
            m = np.clip(((w[:, :, 2] - w[:, :, 0]) - 10) / 40, 0, 1)
        rgba = np.dstack([np.clip(w * 1.0 + 40, 0, 255), (m * 255)]).astype(np.uint8)
        Image.fromarray(rgba, "RGBA").save(os.path.join(out, f"ch_{name}_{k}.png"))

# plain floor: top 34 % of the straight tile (pure paving), mirrored to fill the square
st = square(os.path.join(src, "t2_dry_straight.png"))
top = st.crop((0, 0, SIZE, int(SIZE * 0.34)))
floor = Image.new("RGB", (SIZE, SIZE))
floor.paste(top, (0, 0))
mid = st.crop((0, 0, SIZE, SIZE // 2 - top.height + 1)).transpose(Image.FLIP_LEFT_RIGHT)
floor.paste(mid, (0, top.height))
floor.paste(top.transpose(Image.FLIP_TOP_BOTTOM).transpose(Image.FLIP_LEFT_RIGHT), (0, SIZE - top.height))
mid2 = st.crop((0, 0, SIZE, SIZE - 2 * top.height - mid.height)).transpose(Image.FLIP_TOP_BOTTOM)
floor.paste(mid2, (0, top.height + mid.height))
floor.save(os.path.join(out, "floor_plain.png"))
print("ok", len(KINDS) * 3 + 1, "tiles")
