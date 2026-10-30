#!/usr/bin/env python3
"""Print WCAG 2.x contrast ratios for the SPRITE theme, both modes.

  contrast.py [profile.json]   default: the live iTerm2 Dynamic Profile

Targets (see docs/design.md): text and ANSI 1-6, 9-14 >= 4.5 (AA);
foreground >= 4.5; bright black (dim text) and cursor >= 3.0.
ANSI 0, 7, 15 are background-ish by convention and are listed without a grade.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIVE = Path.home() / "Library/Application Support/iTerm2/DynamicProfiles/sprite.json"
STARSHIP = ROOT / "starship" / "starship.toml"


def lum(h):
    h = h.lstrip("#")
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    v = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in v]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def grade(r, target):
    return "ok" if r >= target else f"LOW (target {target})"


def to_hex(c):
    return "#%02X%02X%02X" % tuple(round(c[k] * 255) for k in ("Red Component", "Green Component", "Blue Component"))


def report_mode(p, mode):
    c = {k[:-len(mode) - 3]: to_hex(v) for k, v in p.items() if k.endswith(f"({mode})") and isinstance(v, dict)}
    bg = c["Background Color"]
    print(f"\n== {mode}  background {bg}")
    rows = [("Foreground Color", 4.5), ("Bold Color", 4.5), ("Link Color", 4.5)]
    rows += [(f"Ansi {i} Color", 4.5) for i in (1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14)]
    rows += [("Ansi 8 Color", 3.0), ("Cursor Color", 3.0)]
    for key, target in rows:
        r = ratio(c[key], bg)
        print(f"  {key:18} {c[key]}  {r:5.2f}  {grade(r, target)}")
    for key in ("Ansi 0 Color", "Ansi 7 Color", "Ansi 15 Color"):
        print(f"  {key:18} {c[key]}  {ratio(c[key], bg):5.2f}  (no target)")
    for fg, b in (("Selected Text Color", "Selection Color"), ("Cursor Text Color", "Cursor Color")):
        r = ratio(c[fg], c[b])
        print(f"  {fg} on {b}: {r:.2f}  {grade(r, 4.5)}")


def report_starship():
    print(f"\n== Starship panels (fixed hex, same in both modes)")
    for line in STARSHIP.read_text().splitlines():
        m = re.search(r'fg:(#[0-9A-Fa-f]{6}).*bg:(#[0-9A-Fa-f]{6})', line)
        if m:
            r = ratio(m[1], m[2])
            print(f"  {m[1]} on {m[2]}  {r:5.2f}  {grade(r, 4.5)}")


if __name__ == "__main__":
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else LIVE
    profile = json.loads(path.read_text())["Profiles"][0]
    print(f"profile: {path}")
    for mode in ("Dark", "Light"):
        report_mode(profile, mode)
    report_starship()
