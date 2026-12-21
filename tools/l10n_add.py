#!/usr/bin/env python3
"""Add or change game strings in all 20 languages at once.

usage: tools/l10n_add.py tools/l10n/<batch>.json
The batch file: { "key": { "ru": "...", "en": "...", "de": "...", ... all 20 ... }, ... }
ru / en go into PandaFalls/Core/Loc.swift (the table), the other 18 into Resources/l10n/loc_<lang>.json.
The script refuses a batch with a missing language or with %d / %@ placeholders that differ from English
(the same rule LocTests checks in CI), so a broken translation never reaches a build.
"""
import json, re, sys, os

ROOT = os.path.join(os.path.dirname(__file__), "..")
LANGS = ["de", "fr", "es", "it", "pt-BR", "nl", "sv", "pl", "tr", "uk", "ar", "id", "th", "vi", "ja", "ko", "zh-Hans", "zh-Hant"]
spec = lambda s: re.findall(r"%[d@]", s)

def esc(s):  # Swift string literal
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")

def main(path):
    batch = json.load(open(path, encoding="utf-8"))
    bad = []
    for k, v in batch.items():
        for l in ["ru", "en"] + LANGS:
            if not v.get(l): bad.append(f"{k}: no {l}")
            elif spec(v[l]) != spec(v["en"]): bad.append(f"{k}: placeholders differ in {l}: {v[l]!r} vs {v['en']!r}")
    if bad:
        print("\n".join(bad)); sys.exit(1)

    sw = os.path.join(ROOT, "PandaFalls/Core/Loc.swift")
    s = open(sw, encoding="utf-8").read()
    end = s.index("    ]\n}\n\n/// \"N moves\"")
    for k, v in batch.items():
        line = f'        "{k}": ("{esc(v["ru"])}", "{esc(v["en"])}"),\n'
        m = re.search(rf'^        "{re.escape(k)}": \(.*\),\n', s, re.M)
        if m: s = s[:m.start()] + line + s[m.end():]; end = s.index("    ]\n}\n\n/// \"N moves\"")
        else: s = s[:end] + line + s[end:]; end += len(line)
    open(sw, "w", encoding="utf-8").write(s)

    for l in LANGS:
        p = os.path.join(ROOT, f"PandaFalls/Resources/l10n/loc_{l}.json")
        d = json.load(open(p, encoding="utf-8"))
        for k, v in batch.items(): d[k] = v[l]
        open(p, "w", encoding="utf-8").write(json.dumps(d, indent=0, ensure_ascii=False) + "\n")
    print(f"{len(batch)} strings x {2 + len(LANGS)} languages")

if __name__ == "__main__":
    main(sys.argv[1])
