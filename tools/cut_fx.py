#!/usr/bin/env python3
"""Effect art Igor drew on a black background -> Resources/Art with real transparency.
python3 tools/cut_fx.py /mnt/project-files/red-panda   (raws in fx/)
fx_win_rays: light on black. Alpha = brightness, colour = the light's own hue at full strength,
so it lays over any background as light (no dark halo)."""
import os, sys
import numpy as np
from PIL import Image

src = os.path.join(sys.argv[1], "fx")
out = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")

a = np.array(Image.open(os.path.join(src, "fx_win_rays.png")).convert("RGB").resize((512, 512), Image.LANCZOS)).astype(float)
m = a.max(-1)
alpha = np.clip((m - 6) / 249, 0, 1)
rgb = np.clip(a / np.maximum(m[..., None], 1) * 255, 0, 255)
# fade to nothing before the picture's edge: a turning square must never show its corners
yy, xx = np.mgrid[0:512, 0:512]
r = np.hypot(xx - 255.5, yy - 255.5) / 256
alpha *= np.clip((1.0 - r) / 0.12, 0, 1)
Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA").save(os.path.join(out, "fx_win_rays.png"))
print("fx_win_rays", "max alpha at the rim", round(float(alpha[0].max()), 3))
