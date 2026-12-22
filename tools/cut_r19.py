#!/usr/bin/env python3
"""Igor's round-19 art (prompts 307-313, magenta background) -> Resources/Art.
python3 tools/cut_r19.py /mnt/project-files/red-panda   (raws in r19/)"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
sys.argv_keep = sys.argv[:]
src = os.path.join(sys.argv[1], "r19")
out = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")


def key(path, soft=0.6):
    """magenta -> alpha, pink fringe pulled back to the picture's own colours; native size"""
    a = np.array(Image.open(path).convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    dist = np.sqrt((255 - r) ** 2 + g ** 2 + (255 - b) ** 2)
    al = np.clip((dist - 110) / 80, 0, 1)
    pink = (r > g + 30) & (b > g + 30)
    c = a.copy()
    c[..., 2] = np.where(pink, g * 0.8, b)
    c[..., 0] = np.where(pink, np.minimum(r, g + 45), r)
    al = np.where(pink & (al < 1), al * soft, al)
    return np.dstack([np.clip(c, 0, 255), al * 255]).astype(np.uint8)


def bbox(a, t=16):
    ys, xs = np.where(a[..., 3] > t)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def save(a, name, size=None):
    im = Image.fromarray(a, "RGBA")
    if size: im = im.resize(size, Image.LANCZOS)
    im.save(os.path.join(out, name))


def fit(a, w, h):
    x0, y0, x1, y1 = bbox(a)
    im = Image.fromarray(a[y0:y1, x0:x1], "RGBA")
    k = min(w / im.width, h / im.height)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c.alpha_composite(im, ((w - im.width) // 2, (h - im.height) // 2))
    return c


# 307: the counting corner with an empty medallion (the number is written on it), a whole-tile overlay
a = key(f"{src}/ov_count_frame_raw.png")
save(a, "ov_count_frame.png", (256, 256))
x0, y0, x1, y1 = bbox(a)
print("count frame bbox", x0 / a.shape[1], y0 / a.shape[0], x1 / a.shape[1], y1 / a.shape[0])

# 308: clear ice, one layer. The middle was painted on magenta: shine and cracks are un-mixed from it
# (pixel = k * white + (1 - k) * magenta, so k = green / 255) and kept as thin white strokes.
raw = np.array(Image.open(f"{src}/ov_ice_clear_raw.png").convert("RGB")).astype(float)
r, g, b = raw[..., 0], raw[..., 1], raw[..., 2]
pink = (r > g + 30) & (b > g + 30)
k = np.clip(g / 255.0, 0, 1)
ice = np.dstack([raw, np.full(r.shape, 255.0)])
ice[pink] = np.dstack([np.full(r.shape, 236.0), np.full(r.shape, 246.0), np.full(r.shape, 255.0),
                       np.clip((k - 0.12) / 0.88, 0, 1) ** 1.3 * 235])[pink]
ice = ice.astype(np.uint8)
x0, y0, x1, y1 = bbox(ice, 200)
save(ice[y0:y1, x0:x1], "ov_ice_clear.png", (256, 256))

# 310: the lesson's paw, no white outline; the arm leaves through the top of the canvas
p = key(f"{src}/paws_raw.png")
half = p.shape[1] // 2
for part, name, w in ((p[:, :half], "paw_point", 291), (p[:, half:], "paw_tap", 297)):
    c = np.array(fit(part, w, 512)).astype(float)
    fade = np.clip(np.arange(512) / 40.0, 0, 1)
    c[..., 3] *= fade[:, None]
    save(c.astype(np.uint8), name + ".png")

# 311: the windmill's stone ring (the inlets are the game's own, drawn only where a channel comes in)
m = key(f"{src}/mill_base_dry_raw.png")
h, w = m.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]
rr = np.hypot(xx - w / 2, yy - h / 2) / w
m[..., 3] = (m[..., 3] * np.clip((0.292 - rr) / 0.006, 0, 1)).astype(np.uint8)
c0, c1 = int(w * 0.2), int(w * 0.8)
save(m[c0:c1, c0:c1], "mill_ring.png", (256, 256))

# 312: the hive spring seen from above (outlet at the bottom, like the old side view)
hv = key(f"{src}/hive_top_raw.png")
x0, y0, x1, y1 = bbox(hv, 200)
save(hv[y0:y1, x0:x1], "hive_source.png", (256, 256))

# 309: the sluice gate, shut and swung aside: an overlay on the channel (posts on the walls, the gap
# between them = the channel). Both from one picture at one scale, the gap's middle on the tile's centre.
gp = key(f"{src}/gate_pair_raw.png")
half = gp.shape[1] // 2
s = 0.30  # round 19: at 0.235 it read as a bolt on a 7x8 board
for part, name in ((gp[:, :half], "ov_gate_shut"), (gp[:, half:], "ov_gate_free")):
    im = Image.fromarray(part, "RGBA")
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    c = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    c.alpha_composite(im, (round(128 - 352 * s), round(128 - 380 * s)))
    c.save(os.path.join(out, name + ".png"))

# 313: winter backdrop of the expedition
Image.open(f"{src}/bg_winter_raw.png").convert("RGB").resize((756, 1344), Image.LANCZOS).save(
    os.path.join(out, "bg_winter.jpg"), quality=88)
print("ok")
