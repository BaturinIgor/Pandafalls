#!/usr/bin/env python3
"""Igor's round-18 art (prompts 299-306, magenta background) -> Resources/Art.
python3 tools/cut_r18.py /mnt/project-files/red-panda   (raws in r18/)"""
import os, sys
import numpy as np
from PIL import Image

src = os.path.join(sys.argv[1], "r18")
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
    """the cut-out centred in a w x h transparent canvas"""
    x0, y0, x1, y1 = bbox(a)
    im = Image.fromarray(a[y0:y1, x0:x1], "RGBA")
    k = min(w / im.width, h / im.height)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c.alpha_composite(im, ((w - im.width) // 2, (h - im.height) // 2))
    return c


# 299: the counting tile's corner bracket, a whole-tile overlay like ov_bolted_v2
for n in (1, 2, 3):
    save(key(f"{src}/ov_count_{n}_raw.png"), f"ov_count_{n}.png", (256, 256))

# 300: the spray out of a leak, three moments in one shared crop (the crack is at 0.5, 0.81 of it)
for n in (1, 2, 3):
    a = key(f"{src}/leak_spray_{n}_raw.png", soft=0.45)
    save(a[215:855, 192:832], f"fx_leak_spray_{n}.png", (256, 256))

# 301: postcard frame with a transparent window
a = key(f"{src}/postcard_frame_raw.png", soft=0.0)
save(a, "postcard_frame.png")
ys, xs = np.where(a[..., 3] < 8)
print("postcard window", xs.min(), ys.min(), xs.max(), ys.max(), "of", a.shape[1], a.shape[0])

# 302: the quiet wooden button, same canvas as btn_brown
fit(key(f"{src}/btn_wood_raw.png"), 281, 158).save(os.path.join(out, "btn_wood.png"))

# 303: "new levels soon"
Image.open(f"{src}/levels_soon_raw.png").convert("RGB").save(os.path.join(out, "levels_soon.jpg"), quality=88)

# 304: the lesson's paw; the arm fades out at the top instead of ending in a cut
for raw, name, w in (("paw_point_v2", "paw_point", 291), ("paw_tap_v2", "paw_tap", 297)):
    c = np.array(fit(key(f"{src}/{raw}_raw.png"), w, 512)).astype(float)
    fade = np.clip(np.arange(512) / 70.0, 0, 1) ** 1.5
    c[..., 3] *= fade[:, None]
    save(c.astype(np.uint8), name + ".png")

# 305: vibration icon and the page dots
fit(key(f"{src}/ic_vibro_raw.png"), 160, 160).save(os.path.join(out, "ic_vibro.png"))
d = key(f"{src}/dots_raw.png")
h = d.shape[1] // 2
fit(d[:, :h], 64, 64).save(os.path.join(out, "dot_on.png"))
fit(d[:, h:], 64, 64).save(os.path.join(out, "dot_off.png"))
print("ok")
