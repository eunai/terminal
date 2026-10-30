#!/usr/bin/env python3
"""Convert SPRITE colors between iterm2/palette.json (hex) and iterm2/sprite.json (iTerm2 floats).

  build-iterm.py build     palette.json -> sprite.json colors + SPRITE-{Dark,Light}.itermcolors
  build-iterm.py extract [out]   sprite.json colors -> palette.json (or out)
  build-iterm.py same A B  exit 0 if two profile JSON files hold the same data
"""
import json
import plistlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PALETTE = ROOT / "iterm2" / "palette.json"
PROFILE = ROOT / "iterm2" / "sprite.json"
MODES = ("Dark", "Light")
CHANNELS = ("Red Component", "Green Component", "Blue Component")


def to_hex(c):
    return "#%02X%02X%02X" % tuple(round(c[k] * 255) for k in CHANNELS)


def to_iterm(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return {"Red Component": r, "Green Component": g, "Blue Component": b,
            "Alpha Component": 1.0, "Color Space": "sRGB"}


def load_profile(path=PROFILE):
    data = json.loads(Path(path).read_text())
    return data, data["Profiles"][0]


def build():
    palette = json.loads(PALETTE.read_text())
    data, p = load_profile()
    p["Use Separate Colors for Light and Dark Mode"] = True
    for mode in MODES:
        for key, hexval in palette[mode.lower()].items():
            p[f"{key} ({mode})"] = to_iterm(hexval)
            if mode == "Dark":
                p[key] = to_iterm(hexval)  # unsuffixed keys mirror dark for older iTerm2
    PROFILE.write_text(json.dumps(data, indent=2) + "\n")
    for mode in MODES:
        preset = {k: to_iterm(v) for k, v in palette[mode.lower()].items() if k != "Tab Color"}
        with open(ROOT / "iterm2" / f"SPRITE-{mode}.itermcolors", "wb") as f:
            plistlib.dump(preset, f)
    print(f"built {PROFILE.name} and SPRITE-{{Dark,Light}}.itermcolors from {PALETTE.name}")


def extract(dest=PALETTE):
    _, p = load_profile()
    out = {"_note": "Edit hex values here, then run ./sync.sh push. Keys are iTerm2 color names."}
    for mode in MODES:
        suffix = f" ({mode})"
        keys = sorted((k for k, v in p.items() if k.endswith(suffix) and isinstance(v, dict)),
                      key=lambda k: (not k.startswith("Ansi"), int(k.split()[1]) if k.startswith("Ansi") else 0, k))
        out[mode.lower()] = {k[:-len(suffix)]: to_hex(p[k]) for k in keys}
    Path(dest).write_text(json.dumps(out, indent=2) + "\n")
    print(f"extracted {dest} from {PROFILE.name}")


def same(a, b):
    sys.exit(0 if json.loads(Path(a).read_text()) == json.loads(Path(b).read_text()) else 1)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "build":
        build()
    elif cmd == "extract":
        extract(*sys.argv[2:3])
    elif cmd == "same" and len(sys.argv) == 4:
        same(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)
