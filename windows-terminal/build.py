#!/usr/bin/env python3
"""Build a theme's Windows Terminal profile and color schemes from themes/<theme>/palette.json, and
merge them into Windows Terminal's settings.json.

  build.py build [THEME [out]]   palette.json -> windows-terminal/<theme>/profile.json (or out)
  build.py push THEME            windows-terminal/<theme>/profile.json -> the live settings.json
  build.py pull THEME            the live settings.json -> windows-terminal/<theme>/profile.json, and
                                 its colors -> palette.json; exit 3 when the theme is not there
  build.py live-part THEME out   the theme's profile and schemes in the live settings.json -> out,
                                 shaped like the repo file, with only the parts found there; exit 3
                                 when none is (push, pull and live-part exit 4 when settings.json
                                 does not parse)
  build.py live THEME            print the live settings.json path
  build.py same A B              exit 0 if two JSON files hold the same data
  build.py global KEY VALUE      set a global setting (a top-level key) in the live settings.json to
                                 the string VALUE, unless it already holds it; install.sh uses it

THEME defaults to sprite. windows-terminal/<theme>/profile.json holds {"profiles": [profile],
"schemes": [...]}: the profile's non-color keys are edited there; the build writes its colorScheme
pair, its tabColor and the schemes. A palette pair gives two schemes, "<THEME> Light" and
"<THEME> Dimmed"; a single palette gives one scheme, "<THEME>", named for both modes. A push replaces
the profile with the same guid and the schemes with the same names, and keeps every other key of
settings.json. settings.json may hold comments and trailing commas; a push writes plain JSON back,
so its comments are lost. A pull takes the profile and schemes found in settings.json, keeps the
repo's copy of any part missing there (a scheme renamed or deleted in Settings), and writes the
colors of the schemes the profile names, its color overrides and its tabColor back into palette.json;
palette keys that have no slot in a scheme keep their values.
"""
import json
import os
import re
import sys
from pathlib import Path

# python3 -I leaves the script's folder out of the import path; the Theme module is in tools/.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import theme  # noqa: E402

APP = "windows-terminal"
ANSI = ("black", "red", "green", "yellow", "blue", "purple", "cyan", "white",
        "brightBlack", "brightRed", "brightGreen", "brightYellow",
        "brightBlue", "brightPurple", "brightCyan", "brightWhite")
# Palette key -> Windows Terminal scheme key: the 20 keys a scheme has.
SLOTS = {"Foreground Color": "foreground", "Background Color": "background",
         "Cursor Color": "cursorColor", "Selection Color": "selectionBackground",
         **{f"Ansi {i} Color": name for i, name in enumerate(ANSI)}}
TAB = "Tab Color"   # goes to the profile's tabColor, one per profile: the Dark palette's


def scheme_names(t):
    """{mode: scheme name} for a theme."""
    upper = t.name.upper()
    if t.paired:
        return {"Light": f"{upper} Light", "Dark": f"{upper} Dimmed"}
    return {"Light": upper, "Dark": upper}


def read_jsonc(path):
    """Parse JSON that may hold // and /* */ comments and trailing commas, as settings.json may.
    Exit 4 when it does not parse, a /* comment left open among the causes."""
    def invalid(reason):
        print(f"{path} is not valid JSON, even allowing comments and trailing commas: {reason}", file=sys.stderr)
        sys.exit(4)

    text = Path(path).read_text(encoding="utf-8-sig")
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1]); i = j + 1
        elif text.startswith("//", i):
            i = text.find("\n", i)
            i = n if i < 0 else i
        elif text.startswith("/*", i):
            end = text.find("*/", i + 2)
            if end < 0:
                invalid(f"unterminated /* comment at character {i}")
            out.append(" "); i = end + 2   # whitespace, so the tokens on either side stay apart
        else:
            out.append(c); i += 1
    # A comma followed only by whitespace and a closing bracket is a trailing comma. Strings are
    # copied whole above, so match outside them by splitting on string tokens.
    parts = re.split(r'("(?:\\.|[^"\\])*")', "".join(out))
    for k in range(0, len(parts), 2):
        parts[k] = re.sub(r",(\s*[}\]])", r"\1", parts[k])
    try:
        return json.loads("".join(parts))
    except json.JSONDecodeError as e:
        invalid(e)


def write_json(path, data, indent=2):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:   # LF, also on Windows
        f.write(json.dumps(data, indent=indent, ensure_ascii=False) + "\n")
    os.replace(tmp, path)   # one write, so Windows Terminal never reloads half a file


def build(name, dest=None):
    t = theme.load(name)
    repo = t.windows_terminal_path
    data = json.loads(repo.read_text(encoding="utf-8"))
    profile = data["profiles"][0]
    palettes = t.mode_palettes()
    names = scheme_names(t)
    schemes = []
    for mode in ("Light", "Dark"):
        if any(s["name"] == names[mode] for s in schemes):
            continue
        colors = palettes[mode]
        scheme = {"name": names[mode]}
        scheme.update({slot: colors[key] for key, slot in SLOTS.items()})
        schemes.append(scheme)
    profile["colorScheme"] = {"light": names["Light"], "dark": names["Dark"]}
    profile["tabColor"] = palettes["Dark"][TAB]
    data["schemes"] = schemes
    write_json(Path(dest) if dest else repo, data)
    if dest:
        return
    unslotted = [k for k in sorted(set(palettes["Dark"]) | set(palettes["Light"])) if k not in SLOTS and k != TAB]
    if t.paired:
        unslotted.append(f"{TAB} (Light palette)")
    print(f"built windows-terminal/{name}/profile.json from palette.json")
    print(f"  no Windows Terminal slot: {', '.join(unslotted)}")


def _theme_part(t, settings, fill=None):
    """The theme's profile and schemes in a settings.json document, shaped like the repo file, with
    only the parts found there, or None when none is. With fill (the repo file's data), a missing
    part is taken from it instead."""
    repo = json.loads(t.windows_terminal_path.read_text(encoding="utf-8"))
    guid = repo["profiles"][0]["guid"].lower()
    profile = next((p for p in _profile_list(settings) if str(p.get("guid", "")).lower() == guid), None)
    schemes = [next((s for s in settings.get("schemes", []) if s.get("name") == r["name"]), None)
               for r in repo["schemes"]]
    if profile is None and not any(schemes):
        return None
    if fill:
        profile = profile or fill["profiles"][0]
        schemes = [s or r for s, r in zip(schemes, fill["schemes"])]
    return {"profiles": [profile] if profile else [], "schemes": [s for s in schemes if s]}


def _profile_list(settings):
    """settings.json's profile list: "profiles" is {"defaults", "list"} or, in old files, a list."""
    profiles = settings.get("profiles")
    if isinstance(profiles, list):
        return profiles
    return profiles.get("list", []) if isinstance(profiles, dict) else []


def _live_settings(t):
    live = t.live(APP)
    return read_jsonc(live) if live.is_file() else {}


def live_part(name, dest):
    t = theme.load(name)
    part = _theme_part(t, _live_settings(t))
    if part is None:
        sys.exit(3)
    write_json(dest, part)


def _hex(value):
    """A Windows Terminal color (#RRGGBB or #rgb) as palette.json writes it: #RRGGBB in upper case."""
    h = str(value).strip().lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    if not re.fullmatch(r"[0-9A-Fa-f]{6}", h):
        sys.exit(f"{value!r} is not a #RRGGBB or #RGB color; fix it in Windows Terminal Settings, then pull")
    return "#" + h.upper()


def pull(name):
    """The theme's part of settings.json -> the repo file, and its colors -> palette.json. Each mode
    takes the colors of the scheme the profile names for it (the theme's own unless the person chose
    another in Settings), then the profile's own color overrides, which move into the palette; the
    build names the theme's schemes in the profile again."""
    t = theme.load(name)
    repo = json.loads(t.windows_terminal_path.read_text(encoding="utf-8"))
    settings = _live_settings(t)
    part = _theme_part(t, settings, fill=repo)
    if part is None:
        sys.exit(3)
    profile = part["profiles"][0]
    known = {s["name"]: s for s in part["schemes"]}
    known.update({s.get("name"): s for s in settings.get("schemes", []) if isinstance(s, dict)})
    chosen = profile.get("colorScheme")
    chosen = {"light": chosen, "dark": chosen} if isinstance(chosen, str) else chosen if isinstance(chosen, dict) else {}
    colors = {}
    for mode, own in scheme_names(t).items():
        name = chosen.get(mode.lower()) or own
        if name not in known:   # a built-in scheme: its colors are in Windows Terminal's defaults.json
            sys.exit(f"the {profile.get('name', t.name)} profile uses color scheme {name!r}, which settings.json "
                     "does not define (a built-in scheme?). In Windows Terminal Settings, duplicate that scheme "
                     "and choose the copy, or choose the theme's own scheme again; then pull.")
        scheme = known[name]
        colors[mode] = {key: _hex(scheme[slot]) for key, slot in SLOTS.items() if slot in scheme}
    for key in ("Foreground Color", "Background Color", "Cursor Color", "Selection Color"):
        if SLOTS[key] in profile:
            value = _hex(profile.pop(SLOTS[key]))
            for mode in colors:
                colors[mode][key] = value
    if profile.get("tabColor"):
        colors["Dark"][TAB] = _hex(profile["tabColor"])
    write_json(t.windows_terminal_path, part)
    t.update_mode_palettes(colors)
    print(f"pulled windows-terminal/{name}/profile.json and themes/{name}/palette.json from {t.live(APP)}")


def _replace_or_append(items, new, same):
    for i, item in enumerate(items):
        if same(item):
            items[i] = new
            return
    items.append(new)


def push(name):
    t = theme.load(name)
    live = t.live(APP)
    repo = json.loads(t.windows_terminal_path.read_text(encoding="utf-8"))
    settings = read_jsonc(live) if live.is_file() else {}
    if not isinstance(settings.get("profiles"), (dict, list)):
        settings["profiles"] = {"list": []}
    profiles = settings["profiles"]
    if isinstance(profiles, dict):
        profiles.setdefault("list", [])
        profiles = profiles["list"]
    new = repo["profiles"][0]
    _replace_or_append(profiles, new, lambda p: str(p.get("guid", "")).lower() == new["guid"].lower())
    schemes = settings.setdefault("schemes", [])
    for scheme in repo["schemes"]:
        _replace_or_append(schemes, scheme, lambda s, n=scheme["name"]: s.get("name") == n)
    write_json(live, settings, indent=4)


def set_global(key, value):
    live = theme.load(theme.DEFAULT).live(APP)   # one settings.json for every theme
    settings = read_jsonc(live) if live.is_file() else {}
    if settings.get(key) == value:
        print(f"ok {key} is {value}")
        return
    settings[key] = value
    write_json(live, settings, indent=4)
    print(f"set {key} to {value}")


def same(a, b):
    sys.exit(0 if json.loads(Path(a).read_text(encoding="utf-8")) == json.loads(Path(b).read_text(encoding="utf-8")) else 1)


if __name__ == "__main__":
    args = sys.argv[1:]
    cmd = args[0] if args else ""
    if cmd == "build" and len(args) in (1, 2, 3):
        build(*args[1:] or [theme.DEFAULT])
    elif cmd == "push" and len(args) == 2:
        push(args[1])
    elif cmd == "pull" and len(args) == 2:
        pull(args[1])
    elif cmd == "live-part" and len(args) == 3:
        live_part(args[1], args[2])
    elif cmd == "live" and len(args) == 2:
        print(theme.load(args[1]).live(APP))
    elif cmd == "global" and len(args) == 3:
        set_global(args[1], args[2])
    elif cmd == "same" and len(args) == 3:
        same(args[1], args[2])
    else:
        sys.exit(__doc__)
