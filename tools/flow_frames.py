#!/usr/bin/env python3
"""Wet tiles that flow: the water of the Gemini flow frames (flow_<kind>_0..3) is laid into the
wet channel art (ch_wet_<kind>, with its moss), so the tile looks the same and only the water
moves. Output Resources/Art/wet_<kind>_<f>.png; the game cross-fades them slowly."""
import os
import numpy as np
from PIL import Image, ImageFilter

ART = os.path.join(os.path.dirname(__file__), "..", "PandaFalls", "Resources", "Art")

def main():
    for k in ["straight", "corner", "t", "cross"]:
        base = Image.open(os.path.join(ART, f"ch_wet_{k}.png")).convert("RGBA")
        b = np.asarray(base).astype(float)
        bw = (b[:, :, 2] > b[:, :, 0] + 45) & (b[:, :, 3] > 200)          # water in the wet tile
        for f in range(4):
            fl = Image.open(os.path.join(ART, f"flow_{k}_{f}.png")).convert("RGBA").resize(base.size, Image.LANCZOS)
            a = np.asarray(fl).astype(float)
            fw = (a[:, :, 2] > a[:, :, 0] + 45) & (a[:, :, 3] > 200)
            m = (bw & fw).astype(np.uint8) * 255
            # soft edge so the swap never shows a seam
            mask = Image.fromarray(m).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.5))
            mk = np.asarray(mask).astype(float)[:, :, None] / 255
            out = b.copy()
            out[:, :, :3] = b[:, :, :3] * (1 - mk) + a[:, :, :3] * mk
            Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(os.path.join(ART, f"wet_{k}_{f}.png"))
    print("ok")

if __name__ == "__main__":
    main()
