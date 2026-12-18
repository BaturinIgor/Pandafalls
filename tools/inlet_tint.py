#!/usr/bin/env python3
"""Gold and honey goal inlets, built from Igor's wet inlet: its water pixels take the liquid colours
of the gold / honey channel (same light and shape, no new drawing). python3 tools/inlet_tint.py"""
import os
import numpy as np
from PIL import Image
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "PandaFalls", "Resources", "Art")
ld = lambda n: np.array(Image.open(os.path.join(A, n)).convert("RGBA")).astype(float)
dry, wet = ld("ov_inlet_dry.png"), ld("ov_inlet_wet.png")
lum = lambda a: a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
water = (wet[..., 3] > 20) & (np.abs(wet[..., :3] - dry[..., :3]).sum(-1) > 25)
ref = ld("ch_wet_straight.png"); refw = (ref[..., 3] > 200) & (ref[..., 2] > ref[..., 0] + 25)
for name in ("gold", "honey"):
    ch = ld(f"ch_{name}_straight.png")
    m = (ch[..., 3] > 200) & refw                      # the liquid band of that channel
    col = ch[m, :3].mean(0); L0 = lum(ch[m]).mean(); Lw = lum(wet[water]).mean()
    out = wet.copy()
    k = (lum(wet[water]) / Lw)[:, None]
    out[water, :3] = np.clip(col * L0 / lum(col[None])[0] * k, 0, 255)
    Image.fromarray(out.astype(np.uint8), "RGBA").save(os.path.join(A, f"ov_inlet_{name}.png"))
    print(name, "water px", int(water.sum()), "colour", col.astype(int))
