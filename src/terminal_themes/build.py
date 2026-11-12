"""The profile build: the build subcommand (iterm2/build.py starts it). Converts a theme's colors
between themes/<theme>/palette.json (hex) and iterm2/<theme>/profile.json (iTerm2 floats), and
writes the shared Auto-swatches triggers into the profile.

  build build [THEME]                    palette.json + auto-swatches/triggers.json -> profile.json + presets
  build extract [THEME [out]]            profile.json colors -> palette.json (or out)
  build extract-triggers THEME [out]     profile.json triggers -> auto-swatches/triggers.json (or out)
  build live THEME                       print the theme's live iTerm2 profile path
  build same A B                         exit 0 if two JSON files hold the same data

THEME defaults to sprite. The theme operations are carried out by the Theme module.
"""
import json
import sys
from pathlib import Path

from . import theme

USAGE = """Convert a theme's colors between themes/<theme>/palette.json (hex) and iterm2/<theme>/profile.json
(iTerm2 floats), and write the shared Auto-swatches triggers into the profile.

  build.py build [THEME]               palette.json + auto-swatches/triggers.json -> profile.json + presets
  build.py extract [THEME [out]]       profile.json colors -> palette.json (or out)
  build.py extract-triggers THEME [out]  profile.json triggers -> auto-swatches/triggers.json (or out)
  build.py live THEME                  print the theme's live iTerm2 profile path
  build.py same A B                    exit 0 if two JSON files hold the same data

THEME defaults to sprite. The theme commands are carried out by the Theme module, src/terminal_themes/theme.py.
"""
OPERATIONS = ("build", "extract", "extract-triggers", "live", "same")


def same_json(a, b):
    """True when two JSON files hold the same data; False when either is missing or not JSON."""
    try:
        return json.loads(Path(a).read_text()) == json.loads(Path(b).read_text())
    except (OSError, ValueError):
        return False


def run(args):
    """Carry out one operation, args as iterm2/build.py takes them; returns the exit status.
    A call that fits no operation prints iterm2/build.py's usage and ends with status 1."""
    cmd = args[0] if args else ""
    if cmd == "build" and len(args) in (1, 2):
        theme.load(*args[1:] or [theme.DEFAULT]).build()
    elif cmd == "extract" and len(args) in (1, 2, 3):
        theme.load(*args[1:2] or [theme.DEFAULT]).extract(*args[2:])
    elif cmd == "extract-triggers" and len(args) in (2, 3):
        theme.load(args[1]).extract_triggers(*args[2:])
    elif cmd == "live" and len(args) == 2:
        print(theme.load(args[1]).live())
    elif cmd == "same" and len(args) == 3:
        return 0 if same_json(args[1], args[2]) else 1
    else:
        sys.exit(USAGE)
    return 0
