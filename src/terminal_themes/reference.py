"""The reference settings: a copy in the repo of the parent profile and of a chosen set of iTerm2 app
settings, which a person reads and applies by hand in iTerm2's Settings window.

  run()      the reference subcommand (./sync.sh reference): read iTerm2's preferences and write
             iterm2/reference/parent-profile.json and app-settings.json; writes nothing else
  status()   the "reference settings" block of ./sync.sh status

The source is `defaults export com.googlecode.iterm2 -`, which only reads and is safe while iTerm2
runs (a Settings change made seconds before may not be in it yet). No command writes these settings
to a Mac. The parent profile is the ordinary profile named "Default" in iTerm2's profile list.

The copy leaves out what belongs to one Mac: the keys in PROFILE_LEFT_OUT, and any key whose value
is (or holds) a path in the home folder or a data blob. The app settings are exactly the keys in
APP_SETTINGS, each at its effective value: a key the preferences do not hold is copied at iTerm2's
built-in default, so a setting that iTerm2 later writes at that default is no change. Status
compares values over exactly the keys the copy would hold. For the parent profile it also counts a
key held at iTerm2's built-in default (profile_defaults.DEFAULTS) the same as a missing key.
"""
import json
import os
import plistlib
import subprocess
import sys

from . import profile_defaults, theme

DOMAIN = "com.googlecode.iterm2"
EXPORT = ("defaults", "export", DOMAIN, "-")
DIR = theme.ITERM2 / "reference"
PARENT = DIR / "parent-profile.json"
APP = DIR / "app-settings.json"
REFRESH = "./sync.sh reference"
# The chosen app settings, with iTerm2's built-in default (v3.7.7; None: no known default, so an
# unset key is left out). The keys come from docs/research/20261111_1050-iterm2-baseline-capture-
# and-install/README.md, Fact 4.
APP_SETTINGS = {
    "TerminalMargin": 5,                       # Appearance > Panes: side margins
    "TerminalVMargin": 2,                      # Appearance > Panes: top and bottom margins
    "ShowPaneTitlesEvenIfOnlyOnePane": False,  # Appearance > Panes: a pane title with one pane
    "SeparateStatusBarsPerPane": False,        # Appearance > Panes: a status bar for each pane
    "EnableProxyIcon": False,                  # Appearance > Windows: the proxy icon in the title bar
    "DimInactiveSplitPanes": True,             # Appearance > Dimming: dim inactive split panes
    "SplitPaneDimmingAmount": 0.4,             # Appearance > Dimming: dimming amount
    "ToolbeltTools": None,                     # the toolbelt's tools (Session Status)
}
# Parent profile keys that belong to one Mac: its GUID, and the keys that hold a path.
PROFILE_LEFT_OUT = ("Guid", "Working Directory", "Background Image Location", "Log Directory")
PARENT_NOTE = ("The owner's parent profile (iTerm2's profile named \"Default\"), for reading and applying "
               "by hand in iTerm2's Settings window; see docs/manual-setup.md. ./sync.sh reference "
               "refreshes it from the owner's Mac. No command writes it to a Mac.")
APP_NOTE = ("A chosen set of the owner's iTerm2 app settings (preference keys of com.googlecode.iterm2), "
            "for reading and applying by hand in iTerm2's Settings window; see docs/manual-setup.md. "
            "./sync.sh reference refreshes it from the owner's Mac. No command writes it to a Mac.")


class Unreadable(Exception):
    """iTerm2's preferences could not be read."""


def read_preferences():
    """iTerm2's preferences as a dict, from `defaults export`; raises Unreadable."""
    try:
        r = subprocess.run(EXPORT, capture_output=True)
    except OSError as e:
        raise Unreadable(str(e)) from None
    if r.returncode != 0:
        raise Unreadable(r.stderr.decode(errors="replace").strip())
    try:
        prefs = plistlib.loads(r.stdout)
    except Exception as e:  # plistlib raises several kinds for a broken export
        raise Unreadable(f"not a property list: {e}") from None
    if not isinstance(prefs, dict):
        raise Unreadable("not a dictionary of preferences")
    return prefs


def _belongs_to_one_mac(value):
    """True when a value is or holds a data blob, a date or a path in the home folder."""
    if isinstance(value, dict):
        return any(_belongs_to_one_mac(v) for v in value.values())
    if isinstance(value, list):
        return any(_belongs_to_one_mac(v) for v in value)
    if isinstance(value, str):
        home = os.path.expanduser("~")
        return value.startswith(("/Users/", "~/")) or value == home or value.startswith(home + "/")
    return not isinstance(value, (bool, int, float))  # bytes, dates and anything else plistlib gives


def parent_copy(prefs):
    """The copy of the parent profile, or None when the preferences hold no ordinary "Default"."""
    for p in prefs.get("New Bookmarks") or []:
        if isinstance(p, dict) and p.get("Name") == theme.PARENT_NAME and not p.get("Is Dynamic Profile"):
            return {k: v for k, v in p.items() if k not in PROFILE_LEFT_OUT and not _belongs_to_one_mac(v)}
    return None


def app_copy(prefs):
    """The chosen app settings at their effective values."""
    out = {}
    for key, default in APP_SETTINGS.items():
        value = prefs.get(key, default)
        if value is not None and not _belongs_to_one_mac(value):
            out[key] = value
    return out


def _document(note, field, data):
    return {"_note": note, field: data}


def _dumps(doc):
    """Stable text: keys sorted at every level, two-space indent, LF and a final newline."""
    return json.dumps(doc, indent=2, sort_keys=True, ensure_ascii=False) + "\n"


def _write(path, doc):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(_dumps(doc))


def _held(path, field):
    """What a reference file holds under `field`, or None when it is missing or broken."""
    try:
        return json.loads(path.read_text(encoding="utf-8"))[field]
    except (OSError, ValueError, KeyError, TypeError):
        return None


def _same(copy, held):
    """Compare by value, as JSON holds it: key order and plist number types do not count."""
    return held is not None and json.loads(json.dumps(copy)) == held


_NO_DEFAULT = object()


def _without_defaults(profile):
    """A profile without the keys held at iTerm2's built-in default, which equal a missing key."""
    if not isinstance(profile, dict):
        return profile
    return {k: v for k, v in profile.items() if profile_defaults.DEFAULTS.get(k, _NO_DEFAULT) != v}


def _rel(path):
    return path.relative_to(theme.ROOT).as_posix()


def run():
    """Write the two reference files from this Mac's preferences; returns the exit status."""
    try:
        prefs = read_preferences()
    except Unreadable as e:
        print(f"iTerm2's preferences could not be read ({' '.join(EXPORT)}): {e}", file=sys.stderr)
        print("Nothing was written.", file=sys.stderr)
        return 1
    parent = parent_copy(prefs)
    if parent is None:
        print(f"iTerm2's preferences hold no profile named \"{theme.PARENT_NAME}\". Nothing was written.",
              file=sys.stderr)
        return 1
    _write(PARENT, _document(PARENT_NOTE, "profile", parent))
    _write(APP, _document(APP_NOTE, "settings", app_copy(prefs)))
    print(f"wrote {_rel(PARENT)} and {_rel(APP)} from iTerm2's preferences")
    return 0


def status():
    print("reference settings:")
    try:
        prefs = read_preferences()
    except Unreadable:
        print(f"  UNKNOWN  iTerm2's preferences could not be read ({' '.join(EXPORT)}); "
              "the reference settings are not compared")
        return
    parent = parent_copy(prefs)
    if not PARENT.is_file():
        print(f"  MISSING  {_rel(PARENT)} -> {REFRESH}")
    elif parent is None:
        print(f"  UNKNOWN  iTerm2's preferences hold no profile named \"{theme.PARENT_NAME}\"; "
              f"{_rel(PARENT)} is not compared")
    elif _same(_without_defaults(parent), _without_defaults(_held(PARENT, "profile"))):
        print(f"  ok       {_rel(PARENT)} matches the parent profile \"{theme.PARENT_NAME}\"")
    else:
        print(f"  DIFFERS  {_rel(PARENT)} differs from the parent profile \"{theme.PARENT_NAME}\" -> {REFRESH}")
    if not APP.is_file():
        print(f"  MISSING  {_rel(APP)} -> {REFRESH}")
    elif _same(app_copy(prefs), _held(APP, "settings")):
        print(f"  ok       {_rel(APP)} matches iTerm2's app settings")
    else:
        print(f"  DIFFERS  {_rel(APP)} differs from iTerm2's app settings -> {REFRESH}")
