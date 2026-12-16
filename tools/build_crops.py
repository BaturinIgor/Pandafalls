#!/usr/bin/env python3
"""For every island step: crop the part of the Gemini island picture that the step adds
(diff against the previous step), square, 256 px -> Resources/Art/build_<island>_<step>.png.
The build bubble on Home shows it in colour, so the player sees what the stars will buy."""
import os
import numpy as np
from PIL import Image, ImageFilter

ART = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")

def load(i, s):
    n = f"island_{i}_base.jpg" if s == 0 else f"island_{i}_step{s}.jpg"
    return Image.open(os.path.join(ART, n)).convert("RGB")

def main():
    for i in range(1, 6):
        for s in range(1, 9):
            a = np.asarray(load(i, s - 1)).astype(int)
            b = np.asarray(load(i, s)).astype(int)
            d = (np.abs(a - b).sum(2) > 90).astype(np.uint8) * 255
            m = Image.fromarray(d).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(9))
            arr = np.asarray(m) > 0
            H, W = arr.shape
            ys, xs = np.where(arr)
            if len(xs) < 50:
                print("!! no change", i, s); continue
            # the biggest blob region: use percentiles so scattered sparkles don't widen the box
            x0, x1 = np.percentile(xs, [3, 97]); y0, y1 = np.percentile(ys, [3, 97])
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            side = max(x1 - x0, y1 - y0) * 1.15 + 20
            side = min(side, W)
            l = int(max(0, min(W - side, cx - side / 2))); t = int(max(0, min(H - side, cy - side / 2)))
            crop = load(i, s).crop((l, t, l + int(side), t + int(side))).resize((256, 256), Image.LANCZOS)
            crop.save(os.path.join(ART, f"build_{i}_{s}.jpg"), quality=90)
    print("ok")

if __name__ == "__main__":
    main()
