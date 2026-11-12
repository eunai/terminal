"""WCAG 2.x contrast ratios for a theme: the contrast subcommand (tools/contrast.py starts it).

  contrast [theme] [profile.json]   default theme: sprite; default profile: the theme's live iTerm2
                                    Dynamic Profile, or iterm2/<theme>/profile.json before the first push

A theme with a palette pair (SPRITE's Light and Dimmed palettes) is graded in both modes; a theme
with a single palette is graded once. The Theme module finds the theme, its live profile and the
colors of each mode.

Targets (see themes/sprite/design.md): text and ANSI 1-6, 9-14 >= 4.5 (AA);
foreground >= 4.5; bright black (dim text) and cursor >= 3.0.
On a light background ANSI 0, 7, 15 are background-ish by convention and are listed without a grade;
on a dark background ANSI 7 and 15 are text colors (>= 4.5) and only ANSI 0 is listed without one.
Starship panels (fg: on bg: in the theme's starship.toml) >= 4.5. Exits 1 if any grade is LOW.
"""
import json
import re
from pathlib import Path

from . import theme


def lum(h):
    h = h.lstrip("#")
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    v = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in v]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


class Report:
    """Prints the graded lines and remembers whether any grade was LOW."""

    def __init__(self):
        self.low = False

    def grade(self, r, target):
        if r >= target:
            return "ok"
        self.low = True
        return f"LOW (target {target})"

    def mode(self, title, c):
        bg = c["Background Color"]
        dark_bg = lum(bg) < 0.18
        print(f"\n== {title}  background {bg}")
        text_ansi = (1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14) + ((7, 15) if dark_bg else ())
        rows = [("Foreground Color", 4.5), ("Bold Color", 4.5), ("Link Color", 4.5)]
        rows += [(f"Ansi {i} Color", 4.5) for i in sorted(text_ansi)]
        rows += [("Ansi 8 Color", 3.0), ("Cursor Color", 3.0)]
        for key, target in rows:
            r = ratio(c[key], bg)
            print(f"  {key:18} {c[key]}  {r:5.2f}  {self.grade(r, target)}")
        for key in ("Ansi 0 Color",) if dark_bg else ("Ansi 0 Color", "Ansi 7 Color", "Ansi 15 Color"):
            print(f"  {key:18} {c[key]}  {ratio(c[key], bg):5.2f}  (no target)")
        for fg, b in (("Selected Text Color", "Selection Color"), ("Cursor Text Color", "Cursor Color")):
            r = ratio(c[fg], c[b])
            print(f"  {fg} on {b}: {r:.2f}  {self.grade(r, 4.5)}")

    def starship(self, path):
        panels = [m for m in (re.search(r'fg:(#[0-9A-Fa-f]{6}).*bg:(#[0-9A-Fa-f]{6})', line)
                              for line in path.read_text(encoding="utf-8").splitlines()) if m]
        if not panels:
            return
        print("\n== Starship panels (fixed hex, same in both modes)")
        for m in panels:
            r = ratio(m[1], m[2])
            print(f"  {m[1]} on {m[2]}  {r:5.2f}  {self.grade(r, 4.5)}")


def run(name=None, profile_path=None):
    """Grade the theme `name` (default: the tool default theme); returns the exit status."""
    t = theme.load(name if name is not None else theme.DEFAULT)
    if profile_path is not None:
        path = Path(profile_path)
    elif t.live().is_file():
        path = t.live()
    else:
        path = t.profile_path
    profile = json.loads(path.read_text())["Profiles"][0]
    print(f"theme: {t.name}\nprofile: {path}")
    report = Report()
    for title, colors in t.modes(profile):
        report.mode(title, colors)
    if (t.dir / "starship.toml").is_file():
        report.starship(t.dir / "starship.toml")
    return 1 if report.low else 0
