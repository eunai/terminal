#!/usr/bin/env python3
"""Convert a theme's colors between themes/<theme>/palette.json (hex) and themes/<theme>/profile.json
(iTerm2 floats), and write the shared Auto-swatches triggers into the profile.

  build-iterm.py build [THEME]               palette.json + auto-swatches/triggers.json -> profile.json + presets
  build-iterm.py extract [THEME [out]]       profile.json colors -> palette.json (or out)
  build-iterm.py extract-triggers THEME [out]  profile.json triggers -> auto-swatches/triggers.json (or out)
  build-iterm.py same A B                    exit 0 if two JSON files hold the same data

THEME defaults to sprite.

A palette is either two palettes keyed by macOS mode ({"light": {...}, "dark": {...}}, as SPRITE's
Light and Dimmed palettes) or one palette shown in both modes ({"palette": {...}}, as the NODE palette).
"""
import json
import plistlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEMES = ROOT / "themes"
TRIGGERS = ROOT / "auto-swatches" / "triggers.json"
TRIGGER_KEYS = ("Triggers Use Interpolated Strings", "Enable Triggers in Interactive Apps", "Triggers")
TRIGGERS_NOTE = ("The Auto-swatches triggers, written into every theme's profile by tools/build-iterm.py. "
                 "Edit here, then ./sync.sh push <theme> for each theme; "
                 "./sync.sh pull brings edits made in iTerm2 Settings back here.")
PALETTE_NOTE = "Edit hex values here, then run ./sync.sh push THEME. Keys are iTerm2 color names."
MODES = ("Dark", "Light")
CHANNELS = ("Red Component", "Green Component", "Blue Component")


def to_hex(c):
    return "#%02X%02X%02X" % tuple(round(c[k] * 255) for k in CHANNELS)


def to_iterm(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return {"Red Component": r, "Green Component": g, "Blue Component": b,
            "Alpha Component": 1.0, "Color Space": "sRGB"}


def theme_dir(theme):
    d = THEMES / theme
    if not (d / "profile.json").is_file():
        known = " ".join(sorted(p.name for p in THEMES.iterdir() if (p / "profile.json").is_file()))
        sys.exit(f"unknown theme {theme!r}; themes: {known}")
    return d


def load_profile(theme):
    data = json.loads((theme_dir(theme) / "profile.json").read_text())
    return data, data["Profiles"][0]


def mode_palettes(palette):
    """{mode: colors} for each macOS mode; a single palette serves both."""
    if "palette" in palette:
        return {mode: palette["palette"] for mode in MODES}
    return {mode: palette[mode.lower()] for mode in MODES}


def build(theme):
    d = theme_dir(theme)
    palette = json.loads((d / "palette.json").read_text())
    data, p = load_profile(theme)
    p["Use Separate Colors for Light and Dark Mode"] = True
    for mode, colors in mode_palettes(palette).items():
        for key, hexval in colors.items():
            p[f"{key} ({mode})"] = to_iterm(hexval)
            if mode == "Dark":
                p[key] = to_iterm(hexval)  # unsuffixed keys mirror dark for older iTerm2
    if TRIGGERS.is_file():
        shared = json.loads(TRIGGERS.read_text())
        for key in TRIGGER_KEYS:
            p[key] = shared[key]
    (d / "profile.json").write_text(json.dumps(data, indent=2) + "\n")
    name = theme.upper()
    if "palette" in palette:
        presets = {f"{name}.itermcolors": palette["palette"]}
    else:
        presets = {f"{name}-{mode}.itermcolors": palette[mode.lower()] for mode in MODES}
    for fname, colors in presets.items():
        with open(d / fname, "wb") as f:
            plistlib.dump({k: to_iterm(v) for k, v in colors.items() if k != "Tab Color"}, f)
    print(f"built themes/{theme}/profile.json and {', '.join(presets)} from palette.json")


def color_keys(p, suffix):
    keys = [k for k, v in p.items() if k.endswith(suffix) and isinstance(v, dict) and "Red Component" in v]
    return sorted(keys, key=lambda k: (not k.startswith("Ansi"), int(k.split()[1]) if k.startswith("Ansi") else 0, k))


def extract(theme, dest=None):
    d = theme_dir(theme)
    dest = Path(dest) if dest else d / "palette.json"
    current = json.loads((d / "palette.json").read_text())
    _, p = load_profile(theme)
    out = {"_note": current.get("_note", PALETTE_NOTE)}
    if "palette" in current:
        # One palette in three copies: (Dark), (Light) and unsuffixed. An edit made in iTerm2
        # Settings changes one copy, so the copy that disagrees with the other two is the edit.
        colors = {}
        for k in color_keys(p, " (Dark)"):
            base = k[:-len(" (Dark)")]
            dark, light, plain = (to_hex(p[x]) if x in p else None for x in (k, f"{base} (Light)", base))
            colors[base] = light if (dark == plain and light and light != dark) else dark
        out["palette"] = colors
    else:
        for mode in MODES:
            suffix = f" ({mode})"
            out[mode.lower()] = {k[:-len(suffix)]: to_hex(p[k]) for k in color_keys(p, suffix)}
    dest.write_text(json.dumps(out, indent=2) + "\n")
    print(f"extracted {dest} from themes/{theme}/profile.json")


def extract_triggers(theme, dest=None):
    dest = Path(dest) if dest else TRIGGERS
    _, p = load_profile(theme)
    if not all(k in p for k in TRIGGER_KEYS):
        return
    out = {"_note": TRIGGERS_NOTE}
    out.update({k: p[k] for k in TRIGGER_KEYS})
    dest.write_text(json.dumps(out, indent=2) + "\n")
    print(f"extracted {dest} from themes/{theme}/profile.json")


def same(a, b):
    sys.exit(0 if json.loads(Path(a).read_text()) == json.loads(Path(b).read_text()) else 1)


if __name__ == "__main__":
    args = sys.argv[1:]
    cmd = args[0] if args else ""
    if cmd == "build" and len(args) in (1, 2):
        build(*args[1:] or ["sprite"])
    elif cmd == "extract" and len(args) in (1, 2, 3):
        extract(*args[1:] or ["sprite"])
    elif cmd == "extract-triggers" and len(args) in (2, 3):
        extract_triggers(*args[1:])
    elif cmd == "same" and len(args) == 3:
        same(args[1], args[2])
    else:
        sys.exit(__doc__)
