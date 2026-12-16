#!/usr/bin/env python3
"""Small pre-blurred copies of the island pictures (<name>_blur.jpg) for the zoomed-out home
backdrop, so the phone never runs a full-screen live blur. Made from Igor's own island art."""
import os, glob
from PIL import Image, ImageFilter
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "PandaFalls", "Resources", "Art")
n = 0
for p in sorted(glob.glob(os.path.join(ART, "island_*.jpg"))):
    if p.endswith("_blur.jpg"): continue
    im = Image.open(p).convert("RGB")
    small = im.resize((im.width // 4, im.height // 4), Image.LANCZOS).filter(ImageFilter.GaussianBlur(6))
    small.save(p[:-4] + "_blur.jpg", quality=80); n += 1
print("blurred", n)
