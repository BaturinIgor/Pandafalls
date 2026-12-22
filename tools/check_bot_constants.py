#!/usr/bin/env python3
"""The journey bots must play the build's economy (round 18: the report described a jug of 25/750 while the
build had 10/500). Reads the defaults out of the Swift code and compares them with tools/bot_journey.py."""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
for k in ("WHATIF", "PIGGY", "COIN_PLUS5", "SAFETY_CAP"): os.environ.pop(k, None)
import bot_journey as j
swift = open(os.path.join(ROOT, "PandaFalls/Core/Player.swift")).read()
def rc(key):
    m = re.search(r'Remote\.int\("%s",\s*(\d+)\)' % key, swift)
    if not m: sys.exit(f"check_bot_constants: Remote.int(\"{key}\") not found in Player.swift")
    return int(m.group(1))
def let(name):
    m = re.search(r'static let %s\s*=\s*(\d+)' % name, swift)
    if not m: sys.exit(f"check_bot_constants: static let {name} not found in Player.swift")
    return int(m.group(1))
pairs = [
    ("piggy_per_win", rc("piggy_per_win"), j.PIGGY_PER_WIN), ("piggy_cap", rc("piggy_cap"), j.PIGGY_CAP),
    ("piggy_open", rc("piggy_open"), j.PIGGY_OPEN), ("price_plus5_coins", rc("price_plus5_coins"), j.COIN_PLUS5),
    ("safety_step", rc("safety_step"), j.SAFETY_MOVES), ("safety_max", rc("safety_max"), j.SAFETY_CAP),
    ("maxLives", let("maxLives"), j.MAX_LIVES), ("adLivesPerDay", let("adLivesPerDay"), j.AD_LIVES_PER_DAY),
    ("ad_boosters_per_day", rc("ad_boosters_per_day"), j.AD_BOOSTERS_PER_DAY),
]
bad = [f"{n}: Swift {a}, bot {b}" for n, a, b in pairs if a != b]
if bad: sys.exit("bot constants differ from the build:\n  " + "\n  ".join(bad))
print("bot constants ok:", len(pairs))
