#!/usr/bin/env python3
"""Apply reviewed text fixes: {"key": {"lang": "new text", ...}, ...}. en/ru live in Core/Loc.swift as
"key": ("ru", "en"), the other languages in Resources/l10n/loc_<lang>.json. Placeholders must stay the same.
usage: tools/l10n_fix.py fixes.json"""
import json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PH = re.compile(r"%(?:\d+\$)?[d@]")
fixes = json.load(open(sys.argv[1]))
swift_p = os.path.join(ROOT, "PandaFalls/Core/Loc.swift"); swift = open(swift_p).read()
def esc(s): return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
STR = r'"((?:[^"\\]|\\.)*)"'
n = 0
files = {}
for key, langs in fixes.items():
    m = re.search(r'(\n\s*"%s":\s*\()%s(,\s*)%s(\))' % (re.escape(key), STR, STR), swift)
    if not m: sys.exit(f"{key}: not in Loc.swift")
    ru, en = m.group(2), m.group(4)
    want = PH.findall(en)
    for lang, text in langs.items():
        if PH.findall(text) != want: sys.exit(f"{key}/{lang}: placeholders {PH.findall(text)} != {want}")
        if lang == "ru": ru = esc(text); n += 1
        elif lang == "en": en = esc(text); n += 1
        else:
            p = os.path.join(ROOT, f"PandaFalls/Resources/l10n/loc_{lang}.json")
            if p not in files: files[p] = json.load(open(p))
            if key not in files[p]: sys.exit(f"{key}: not in {lang}")
            files[p][key] = text; n += 1
    swift = swift[:m.start()] + m.group(1) + '"' + ru + '"' + m.group(3) + '"' + en + '"' + m.group(5) + swift[m.end():]
open(swift_p, "w").write(swift)
for p, d in files.items():
    json.dump(d, open(p, "w"), ensure_ascii=False, indent=0); open(p, "a").write("\n")
print("fixed", n, "strings in", len(files) + 1, "files")
