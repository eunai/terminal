#!/usr/bin/env python3
"""Print WCAG 2.x contrast ratios for a theme (default: sprite).

  contrast.py [theme] [profile.json]   default profile: the theme's live iTerm2 Dynamic Profile,
                                       or iterm2/<theme>/profile.json before the first push

Starts the tool's contrast subcommand (terminal-themes contrast, in src/terminal_themes/contrast.py)
through uv, with the same arguments, output and exit status. Runs on the Mac's own python3.
"""
import sys
from pathlib import Path

# python3 -I leaves the script's folder out of the import path; launch.py is in this folder.
sys.path.insert(0, str(Path(__file__).resolve().parent))
import launch  # noqa: E402

launch.tool("--wrapper", "contrast", *sys.argv[1:])
