"""Start the tool, terminal-themes, through uv from this checkout: for tools/contrast.py and
iterm2/build.py, which documents call with the Mac's own python3 (3.9 or later, standard library).

  launch.tool(*args)   replace this process with `uv run ... terminal-themes *args`; with no uv on
                       PATH, print the message that names `brew install uv` and the manual setup
                       guide, and exit 2
"""
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MISSING_UV = ("terminal-themes runs through uv, which is not installed (not on PATH).\n"
              "Install it with Homebrew: brew install uv (see Daily tooling in docs/manual-setup.md).\n")


def tool(*args):
    uv = shutil.which("uv")
    if uv is None:
        sys.stderr.write(MISSING_UV)
        sys.exit(2)
    # --frozen: run the environment uv.lock pins, without resolving again (no network).
    os.execv(uv, [uv, "run", "--quiet", "--frozen", "--project", str(ROOT), "terminal-themes", *args])
