#!/usr/bin/env python3
"""Convert a theme's colors between themes/<theme>/palette.json (hex) and iterm2/<theme>/profile.json
(iTerm2 floats), and write the shared Auto-swatches triggers into the profile.

  build.py build [THEME]               palette.json + auto-swatches/triggers.json -> profile.json + presets
  build.py extract [THEME [out]]       profile.json colors -> palette.json (or out)
  build.py extract-triggers THEME [out]  profile.json triggers -> auto-swatches/triggers.json (or out)
  build.py live THEME                  print the theme's live iTerm2 profile path
  build.py same A B                    exit 0 if two JSON files hold the same data

THEME defaults to sprite. Starts the tool's build subcommand (terminal-themes build, in
src/terminal_themes/build.py) through uv, with the same arguments, output and exit status.
Runs on the Mac's own python3.
"""
import sys
from pathlib import Path

# python3 -I leaves the script's folder out of the import path; launch.py is in tools/.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import launch  # noqa: E402

launch.tool("--wrapper", "build", *sys.argv[1:])
