#!/usr/bin/env python3
"""Cut Igor's Gemini sheets (magenta #FF00FF background) into game sprites.

Usage: python3 tools/cut_art.py RAW_DIR [--check]
RAW_DIR = folder with the raw Gemini files (private repo ai-arts/pandafalls/raw).
Writes PandaFalls/Resources/Art/*.png (sprites, transparent) and *.jpg (full backgrounds).
--check writes tools/_contact.png with every cut sprite and its name, for a visual check.
Art is never drawn here: we only key out magenta, despill the edge, trim and scale.
"""
import json, sys, glob, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "PandaFalls", "Resources", "Art")

def key(a):
    """alpha from distance to magenta; despill the pink fringe.
    In a 3 px band around the edge every pixel loses all magenta excess (r,b above g), so antialiased
    edges turn neutral instead of purple; inside the sprite only strong pink is touched, so real
    pink/purple art (flowers, sunset) stays."""
    a = a.astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    d = np.abs(r - 255) + g + np.abs(b - 255)
    alpha = np.clip((d - 90) / 160.0, 0, 1)
    band = ndimage.binary_dilation(alpha < 0.98, iterations=3)
    excess = np.clip(np.minimum(r, b) - g, 0, None)
    inner = np.clip(excess - 40, 0, None) * (1 - alpha * 0.6) * 0.6
    sub = np.where(band, excess, inner)
    rgb = a[..., :3].copy()
    rgb[..., 0] -= sub.astype(int)
    rgb[..., 2] -= sub.astype(int)
    return np.clip(rgb, 0, 255).astype(np.uint8), alpha

def components(path, minarea=1500):
    a = np.array(Image.open(path).convert("RGB"))
    rgb, alpha = key(a)
    fg = alpha > 0.5
    fg = ndimage.binary_opening(fg, iterations=2)
    lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=6))
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
        if h * w < minarea:
            continue
        m = (lab[sl] == i + 1)
        al = (alpha[sl] * m * 255).astype(np.uint8)
        al = ndimage.grey_erosion(al, size=(2, 2))
        im = Image.fromarray(np.dstack([rgb[sl], al]), "RGBA")
        out.append((sl[1].start, sl[0].start, h, im))
    # reading order: group into rows by vertical overlap of centres
    out.sort(key=lambda t: t[1] + t[2] / 2)
    rows, cur, last = [], [], None
    for t in out:
        cy = t[1] + t[2] / 2
        if last is not None and cy - last > max(40, t[2] * 0.45):
            rows.append(cur); cur = []
        cur.append(t); last = cy if not cur[:-1] else last
        if len(cur) == 1: last = cy
    if cur: rows.append(cur)
    res = []
    for r in rows:
        res += [t[3] for t in sorted(r, key=lambda t: t[0])]
    return res

def save(im, name, size):
    im = im.crop(im.getbbox() or (0, 0, im.width, im.height))
    s = size / max(im.size)
    if s < 1:
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    return im

def single(path):
    a = np.array(Image.open(path).convert("RGB"))
    rgb, alpha = key(a)
    m = ndimage.binary_opening(alpha > 0.5, iterations=2)
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=6))
    if n > 1:  # keep the biggest blob (drops stray sparks)
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = lab == (1 + int(np.argmax(sizes)))
    else:
        keep = lab > 0
    al = (alpha * keep * 255).astype(np.uint8)
    return Image.fromarray(np.dstack([rgb, al]), "RGBA")

def main():
    raw = sys.argv[1]
    check = "--check" in sys.argv
    cfg = json.load(open(os.path.join(ROOT, "tools", "art_map.json")))
    os.makedirs(OUT, exist_ok=True)
    made = []
    for sheet, spec in cfg["sheets"].items():
        sp = components(os.path.join(raw, sheet))
        if len(sp) != len(spec["names"]):
            print(f"!! {sheet}: {len(sp)} sprites, {len(spec['names'])} names")
        for im, name in zip(sp, spec["names"]):
            if name:
                made.append((name, save(im, name, spec["size"])))
    for sheet, spec in cfg["frames"].items():
        sp = components(os.path.join(raw, sheet))
        for im, name in zip(sp, spec["names"]):
            made.append((name, save(im, name, spec["size"])))
    for f, spec in cfg["singles"].items():
        im = single(os.path.join(raw, f))
        if spec.get("neutral"):   # see-through art (mist): magenta tints its soft edges -> grey them
            a = np.array(im).astype(float)
            lum = a[..., 1] * 0.7 + a[..., 2] * 0.3          # green/blue only: the magenta red is ignored
            for ch, k in ((0, 0.93), (1, 0.98), (2, 1.06)):
                a[..., ch] = lum * k
            im = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
        made.append((spec["name"], save(im, spec["name"], spec["size"])))
    for pat, name in cfg["backgrounds"].items():
        for f in sorted(glob.glob(os.path.join(raw, pat))):
            stem = os.path.splitext(os.path.basename(f))[0]
            if "_try" in stem or "_old" in stem or stem.endswith("_dry"):
                continue
            n = name.replace("{stem}", stem)
            im = Image.open(f).convert("RGB")
            if im.width > 1080:
                im = im.resize((1080, round(im.height * 1080 / im.width)), Image.LANCZOS)
            im.save(os.path.join(OUT, n + ".jpg"), quality=86, optimize=True)
    print(f"{len(made)} sprites -> {OUT}")
    if check:
        cols = 10; cell = 120
        rows = (len(made) + cols - 1) // cols
        c = Image.new("RGB", (cols * cell, rows * (cell + 14)), (60, 120, 60))
        d = ImageDraw.Draw(c)
        for i, (n, im) in enumerate(made):
            t = im.copy(); t.thumbnail((cell - 8, cell - 8))
            x, y = (i % cols) * cell, (i // cols) * (cell + 14)
            c.paste(t, (x + 4, y + 4), t); d.text((x + 2, y + cell), n[:19], fill=(255, 255, 255))
        c.save(os.path.join(ROOT, "tools", "_contact.png"))

if __name__ == "__main__":
    main()
