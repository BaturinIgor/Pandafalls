#!/usr/bin/env python3
"""Gameplay frames (branch `gameplay`, <scene>_<nnn>.jpg) -> contact sheets for reviewers.
Usage: storyboard.py <frames_dir> <out_dir> [cols=6] [scale=0.42]"""
import sys, os, re, collections
from PIL import Image, ImageDraw

def main():
    src, out = sys.argv[1], sys.argv[2]
    cols = int(sys.argv[3]) if len(sys.argv) > 3 else 6
    scale = float(sys.argv[4]) if len(sys.argv) > 4 else 0.42
    os.makedirs(out, exist_ok=True)
    scenes = collections.defaultdict(list)
    for f in sorted(os.listdir(src)):
        m = re.match(r"(.+)_(\d{3})\.jpg$", f)
        if m: scenes[m.group(1)].append(f)
    for name, files in scenes.items():
        per = cols * 4
        for page in range(0, len(files), per):
            chunk = files[page:page + per]
            im0 = Image.open(os.path.join(src, chunk[0]))
            w, h = int(im0.width * scale), int(im0.height * scale)
            rows = (len(chunk) + cols - 1) // cols
            sheet = Image.new("RGB", (cols * (w + 6) + 6, rows * (h + 22) + 6), (30, 30, 34))
            d = ImageDraw.Draw(sheet)
            for i, f in enumerate(chunk):
                x, y = 6 + (i % cols) * (w + 6), 6 + (i // cols) * (h + 22)
                sheet.paste(Image.open(os.path.join(src, f)).convert("RGB").resize((w, h)), (x, y + 16))
                n = int(f[-7:-4])
                d.text((x + 2, y + 2), f"{n * 0.35:.2f}s", fill=(240, 240, 240))
            sheet.save(os.path.join(out, f"{name}_p{page // per + 1}.jpg"), quality=80)
            print(name, page // per + 1, len(chunk))

if __name__ == "__main__":
    main()
