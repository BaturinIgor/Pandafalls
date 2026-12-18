"""App Store screenshots: caption + game shot on a blurred sky-island backdrop, 1320×2868 (6.9").
Usage: FONTS_DIR=/tmp/fonts python3 tools/store/compose.py RAW_DIR OUT_DIR
RAW_DIR has <name>__<lang>__store.png (ScreenshotTests, sizes=store) ->
OUT_DIR/<asc-locale>/APP_IPHONE_67/<n>_<name>.png (upload with asc.yml `shots_push`, SHOTS_DIR=OUT_DIR).
Needs Pillow with raqm (Thai marks, Arabic joining) and Noto Black fonts for ja/ko/zh/th/ar in FONTS_DIR."""
import os, sys, glob, json
from PIL import Image, ImageDraw, ImageFilter, ImageFont, features
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..", "..")
RES = os.path.join(ROOT, "PandaFalls", "Resources")
CAP = json.load(open(os.path.join(HERE, "captions.json"), encoding="utf-8"))
W, H = 1320, 2868
ORDER = ["level", "level_gold", "win", "home", "map", "expedition"]
BG = {"level": 1, "level_gold": 2, "win": 3, "home": 4, "map": 5, "expedition": 2}
LOCS = {"en": ["en-US", "en-GB", "en-AU", "en-CA"], "fr": ["fr-FR", "fr-CA"], "es": ["es-ES", "es-MX"],
        "de": ["de-DE"], "nl": ["nl-NL"], "ar": ["ar-SA"]}
NOTO = {"ja": "NotoSansCJKjp-Black.otf", "ko": "NotoSansCJKkr-Black.otf", "zh-Hans": "NotoSansCJKsc-Black.otf",
        "zh-Hant": "NotoSansCJKtc-Black.otf", "th": "NotoSansThai-Black.ttf", "ar": "NotoSansArabic-Black.ttf"}

def font_for(lang, size):
    path = os.path.join(RES, "Fonts", "Nunito-Black.ttf")
    if lang in NOTO:
        path = os.path.join(os.environ.get("FONTS_DIR", "/tmp/fonts"), NOTO[lang])
        if not os.path.exists(path): sys.exit(f"missing font {path}")
    return ImageFont.truetype(path, size, layout_engine=ImageFont.Layout.RAQM)

def wrap(draw, text, f, maxw):
    if "\n" in text: return text.split("\n")          # hand-made breaks (Japanese)
    words = text.split(" ") if " " in text else list(text)
    sep = " " if " " in text else ""
    full = sep.join(words)
    if draw.textlength(full, font=f) <= maxw: return [full]
    best = None                                         # two balanced lines, no lonely last word
    for i in range(1, len(words)):
        a, b = sep.join(words[:i]), sep.join(words[i:])
        m = max(draw.textlength(a, font=f), draw.textlength(b, font=f))
        if m <= maxw and (best is None or m < best[0]): best = (m, [a, b])
    return best[1] if best else [full]

def caption(img, lang, text):
    d = ImageDraw.Draw(img)
    size = 118
    while True:
        f = font_for(lang, size)
        lines = wrap(d, text, f, W - 170)
        if (len(lines) <= 2 and all(d.textlength(l, font=f) <= W - 170 for l in lines)) or size <= 64: break
        size -= 6
    lh = int(size * 1.25); y0 = 150 + (2 - len(lines)) * lh // 2
    for i, ln in enumerate(lines):
        tw = d.textlength(ln, font=f)
        d.text(((W - tw) / 2, y0 + i * lh), ln, font=f, fill=(255, 250, 236), stroke_width=11, stroke_fill=(110, 52, 22))

def compose(raw, lang, name):
    bg = Image.open(os.path.join(RES, "Art", f"bg_world_{BG[name]}.jpg")).convert("RGB")
    s = max(W / bg.width, H / bg.height); bg = bg.resize((int(bg.width * s) + 1, int(bg.height * s) + 1))
    bg = bg.crop(((bg.width - W) // 2, (bg.height - H) // 2, (bg.width - W) // 2 + W, (bg.height - H) // 2 + H))
    bg = Image.blend(bg.filter(ImageFilter.GaussianBlur(26)), Image.new("RGB", (W, H), (30, 60, 90)), 0.22)
    shot = Image.open(raw).convert("RGB")
    sw = int(W * 0.80); sh = int(shot.height * sw / shot.width)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    mask = Image.new("L", (sw, sh), 0); ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw, sh), 70, fill=255)
    x = (W - sw) // 2; y = H - sh - 70
    shadow = Image.new("L", (W, H), 0); ImageDraw.Draw(shadow).rounded_rectangle((x, y + 18, x + sw, y + sh + 18), 70, fill=150)
    bg.paste((15, 25, 40), (0, 0), shadow.filter(ImageFilter.GaussianBlur(30)))
    frame = Image.new("L", (W, H), 0); ImageDraw.Draw(frame).rounded_rectangle((x - 14, y - 14, x + sw + 14, y + sh + 14), 84, fill=255)
    bg.paste((255, 247, 228), (0, 0), frame)
    bg.paste(shot, (x, y), mask)
    caption(bg, lang, CAP[lang][name])
    return bg

if __name__ == "__main__":
    raw_dir, out = sys.argv[1], sys.argv[2]
    if not features.check("raqm"): sys.exit("Pillow without raqm: Thai/Arabic would render wrong")
    langs = sorted({os.path.basename(p).split("__")[1] for p in glob.glob(os.path.join(raw_dir, "*__store.png"))})
    for lang in langs:
        for n, name in enumerate(ORDER, 1):
            p = os.path.join(raw_dir, f"{name}__{lang}__store.png")
            if not os.path.exists(p): print("missing", p); continue
            img = compose(p, lang, name)
            assert img.size == (W, H)
            for loc in LOCS.get(lang, [lang]):
                o = os.path.join(out, loc, "APP_IPHONE_67"); os.makedirs(o, exist_ok=True)
                img.save(os.path.join(o, f"{n}_{name}.png"), optimize=True)
        print(lang, "ok")
