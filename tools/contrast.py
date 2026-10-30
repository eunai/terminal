#!/usr/bin/env python3
"""Print WCAG 2.x contrast ratios for a theme (default: sprite).

  contrast.py [theme] [profile.json]   default profile: the theme's live iTerm2 Dynamic Profile,
                                       or themes/<theme>/profile.json before the first push

A theme with Light and Dimmed palettes is graded in both modes; a theme with one palette
(themes/<theme>/palette.json holds "palette") is graded once.

Targets (see themes/sprite/design.md): text and ANSI 1-6, 9-14 >= 4.5 (AA);
foreground >= 4.5; bright black (dim text) and cursor >= 3.0.
On a light background ANSI 0, 7, 15 are background-ish by convention and are listed without a grade;
on a dark background ANSI 7 and 15 are text colors (>= 4.5) and only ANSI 0 is listed without one.
Starship panels (fg: on bg: in the theme's starship.toml) >= 4.5. Exits 1 if any grade is LOW.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEMES = ROOT / "themes"
LIVE_DIR = Path.home() / "Library/Application Support/iTerm2/DynamicProfiles"
low = False


def lum(h):
    h = h.lstrip("#")
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    v = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in v]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def grade(r, target):
    global low
    if r >= target:
        return "ok"
    low = True
    return f"LOW (target {target})"


def to_hex(c):
    return "#%02X%02X%02X" % tuple(round(c[k] * 255) for k in ("Red Component", "Green Component", "Blue Component"))


def report_mode(p, mode, title):
    c = {k[:-len(mode) - 3]: to_hex(v) for k, v in p.items() if k.endswith(f"({mode})") and isinstance(v, dict)}
    bg = c["Background Color"]
    dark_bg = lum(bg) < 0.18
    print(f"\n== {title}  background {bg}")
    text_ansi = (1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14) + ((7, 15) if dark_bg else ())
    rows = [("Foreground Color", 4.5), ("Bold Color", 4.5), ("Link Color", 4.5)]
    rows += [(f"Ansi {i} Color", 4.5) for i in sorted(text_ansi)]
    rows += [("Ansi 8 Color", 3.0), ("Cursor Color", 3.0)]
    for key, target in rows:
        r = ratio(c[key], bg)
        print(f"  {key:18} {c[key]}  {r:5.2f}  {grade(r, target)}")
    for key in ("Ansi 0 Color",) if dark_bg else ("Ansi 0 Color", "Ansi 7 Color", "Ansi 15 Color"):
        print(f"  {key:18} {c[key]}  {ratio(c[key], bg):5.2f}  (no target)")
    for fg, b in (("Selected Text Color", "Selection Color"), ("Cursor Text Color", "Cursor Color")):
        r = ratio(c[fg], c[b])
        print(f"  {fg} on {b}: {r:.2f}  {grade(r, 4.5)}")


def report_starship(path):
    panels = [m for m in (re.search(r'fg:(#[0-9A-Fa-f]{6}).*bg:(#[0-9A-Fa-f]{6})', line)
                          for line in path.read_text().splitlines()) if m]
    if not panels:
        return
    print(f"\n== Starship panels (fixed hex, same in both modes)")
    for m in panels:
        r = ratio(m[1], m[2])
        print(f"  {m[1]} on {m[2]}  {r:5.2f}  {grade(r, 4.5)}")


def main(args):
    theme = args[0] if args else "sprite"
    d = THEMES / theme
    if not (d / "profile.json").is_file():
        known = " ".join(sorted(p.name for p in THEMES.iterdir() if (p / "profile.json").is_file()))
        sys.exit(f"usage: contrast.py [theme] [profile.json]\nunknown theme {theme!r}; themes: {known}")
    if len(args) > 1:
        path = Path(args[1])
    elif (LIVE_DIR / f"{theme}.json").is_file():
        path = LIVE_DIR / f"{theme}.json"
    else:
        path = d / "profile.json"
    profile = json.loads(path.read_text())["Profiles"][0]
    print(f"theme: {theme}\nprofile: {path}")
    if "palette" in json.loads((d / "palette.json").read_text()):
        report_mode(profile, "Dark", f"{theme.upper()} palette")
    else:
        for mode in ("Dark", "Light"):
            report_mode(profile, mode, mode)
    if (d / "starship.toml").is_file():
        report_starship(d / "starship.toml")
    sys.exit(1 if low else 0)


if __name__ == "__main__":
    main(sys.argv[1:])
