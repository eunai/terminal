"""The checkout folder as the commands print it and link to it.

./sync.sh and ./install.sh pass their own folder, spelled as the shell reached it, in
TERMINAL_THEMES_ROOT; the status lines, the symlink targets and the "pulled ... into" line use that
spelling, as the Bash scripts did. The Theme module's paths use the resolved folder. A value that
names another folder is ignored.
"""
import os

from . import theme


def root():
    given = os.environ.get("TERMINAL_THEMES_ROOT")
    try:
        if given and os.path.samefile(given, theme.ROOT):
            return given
    except OSError:
        pass
    return str(theme.ROOT)


def home():
    """HOME as the shell spells it, for the paths the status lines and the install steps print."""
    return os.environ.get("HOME") or os.path.expanduser("~")
