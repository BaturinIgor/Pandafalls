#!/usr/bin/env python3
"""Expedition theme 2 "Winter Festival": Igor's Gemini art -> Resources/Art, cut like theme 1.

Usage: python3 tools/cut_exp2.py RAW_DIR [--check]
RAW_DIR = the folder with chapter_1..4.png, gifts.png, prize_tree.png (red-panda/expedition2;
the raws stay in the private art repo and are never copied here).

  chapter_N.png  -> exp2_chapter_N.jpg   1080 px wide JPEG, as exp_chapter_N.jpg
  gifts.png      -> gift_s / gift_m / gift_l.png   three sprites, longest side 256, as shell_s/m/l
  prize_tree.png -> prize_tree.png       longest side 512, transparent, as prize_fountain.png

Art is never drawn here: magenta is keyed out, the pink fringe is removed, the sprite is trimmed
and scaled. --check also writes tools/_exp2_check.png (every sprite on a dark and a light ground).
Only numpy and PIL are needed (cut_art.py wants scipy too)."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "PandaFalls", "Resources", "Art")


def grow(mask, r):
    """binary dilation by r px (PIL max filter on an 8-bit mask)"""
    im = Image.fromarray((mask * 255).astype(np.uint8), "L").filter(ImageFilter.MaxFilter(2 * r + 1))
    return np.array(im) > 127


def key(a):
    """Alpha from the distance to magenta, as cut_art.key; the art has a soft glow painted over the
    magenta (pink halo around the gifts), which is not part of the object: a pixel counts as glow
    when both red and blue stand far above green, and loses alpha by that excess."""
    a = a.astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    d = np.abs(r - 255) + g + np.abs(b - 255)
    alpha = np.clip((d - 90) / 160.0, 0, 1)
    excess = np.clip(np.minimum(r, b) - g, 0, None)          # how magenta a pixel is
    edge = grow(alpha < 0.98, 3)                              # a 3 px band along the cut
    halo = np.clip((excess - 70) / 90.0, 0, 1)                # glow over magenta, anywhere near the edge
    near = grow(alpha < 0.5, 14)
    alpha = np.where(near, alpha * (1 - halo), alpha)
    rgb = a.copy()
    sub = np.where(edge | near, excess, np.clip(excess - 40, 0, None) * 0.6)
    rgb[..., 0] -= sub
    rgb[..., 2] -= sub
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
    return out


def trim(rgba, pad=2):
    """crop to the visible part; specks under 5 % alpha do not count"""
    al = rgba[..., 3] > 12
    ys, xs = np.where(al)
    y0, y1, x0, x1 = max(0, ys.min() - pad), ys.max() + 1 + pad, max(0, xs.min() - pad), xs.max() + 1 + pad
    return rgba[y0:y1, x0:x1]


def save(rgba, name, size):
    im = Image.fromarray(trim(rgba), "RGBA")
    s = size / max(im.size)
    if s < 1:
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    return im


def split_columns(rgba, n):
    """the sheet holds n objects side by side: cut at the widest empty gaps between them"""
    solid = (rgba[..., 3] > 60).sum(0) > 2
    gaps, start = [], None
    for x, s in enumerate(solid):
        if not s and start is None:
            start = x
        if s and start is not None:
            if start > 0:
                gaps.append((x - start, (start + x) // 2))
            start = None
    cuts = sorted(c for _, c in sorted(gaps, reverse=True)[:n - 1])
    if len(cuts) != n - 1:
        sys.exit(f"gifts sheet: expected {n} objects, found {len(cuts) + 1}")
    edges = [0] + cuts + [rgba.shape[1]]
    return [rgba[:, edges[i]:edges[i + 1]] for i in range(n)]


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    raw = sys.argv[1]
    made = []
    for i in range(1, 5):
        im = Image.open(os.path.join(raw, f"chapter_{i}.png")).convert("RGB")
        if im.width > 1080:
            im = im.resize((1080, round(im.height * 1080 / im.width)), Image.LANCZOS)
        im.save(os.path.join(OUT, f"exp2_chapter_{i}.jpg"), quality=86, optimize=True)
        print(f"exp2_chapter_{i}.jpg", im.size)
    sheet = key(np.array(Image.open(os.path.join(raw, "gifts.png")).convert("RGB")))
    for part, name in zip(split_columns(sheet, 3), ("gift_s", "gift_m", "gift_l")):
        made.append((name, save(part, name, 256)))
    tree = key(np.array(Image.open(os.path.join(raw, "prize_tree.png")).convert("RGB")))
    made.append(("prize_tree", save(tree, "prize_tree", 512)))
    for name, im in made:
        print(name + ".png", im.size)
    if "--check" in sys.argv:
        cell = 520
        c = Image.new("RGB", (cell * len(made), cell * 2), (40, 60, 90))
        c.paste((245, 235, 205), (0, cell, cell * len(made), cell * 2))
        for i, (_, im) in enumerate(made):
            for row in (0, 1):
                c.paste(im, (i * cell + (cell - im.width) // 2, row * cell + (cell - im.height) // 2), im)
        c.save(os.path.join(ROOT, "tools", "_exp2_check.png"))


if __name__ == "__main__":
    main()
