#!/usr/bin/env python3
"""Convert a theme's colors between themes/<theme>/palette.json (hex) and iterm2/<theme>/profile.json
(iTerm2 floats), and write the shared Auto-swatches triggers into the profile.

  build.py build [THEME]               palette.json + auto-swatches/triggers.json -> profile.json + presets
  build.py extract [THEME [out]]       profile.json colors -> palette.json (or out)
  build.py extract-triggers THEME [out]  profile.json triggers -> auto-swatches/triggers.json (or out)
  build.py live THEME                  print the theme's live iTerm2 profile path
  build.py same A B                    exit 0 if two JSON files hold the same data

THEME defaults to sprite. The theme commands are carried out by the Theme module, tools/theme.py.
"""
import json
import sys
from pathlib import Path

# python3 -I leaves the script's folder out of the import path; the Theme module is in tools/.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import theme  # noqa: E402


def same(a, b):
    sys.exit(0 if json.loads(Path(a).read_text()) == json.loads(Path(b).read_text()) else 1)


if __name__ == "__main__":
    args = sys.argv[1:]
    cmd = args[0] if args else ""
    if cmd == "build" and len(args) in (1, 2):
        theme.load(*args[1:] or [theme.DEFAULT]).build()
    elif cmd == "extract" and len(args) in (1, 2, 3):
        theme.load(*args[1:2] or [theme.DEFAULT]).extract(*args[2:])
    elif cmd == "extract-triggers" and len(args) in (2, 3):
        theme.load(args[1]).extract_triggers(*args[2:])
    elif cmd == "live" and len(args) == 2:
        print(theme.load(args[1]).live("iterm2"))
    elif cmd == "same" and len(args) == 3:
        same(args[1], args[2])
    else:
        sys.exit(__doc__)
