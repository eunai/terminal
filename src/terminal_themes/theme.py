"""The Theme module: every fact about a theme in one place, for the rest of the tool.

  theme.load(name) -> Theme      ends with "unknown theme ...; themes: ..." for an unknown name
  theme.names()                  the themes: the folders in themes/ with a palette.json
  theme.folders()                every folder in themes/, palette.json or not
  theme.DEFAULT                  the theme a command acts on when given none
  Theme.live()                   the live profile: iTerm2's Dynamic Profile file for the theme
  Theme.mode_palettes()          {"Dark": colors, "Light": colors} from palette.json
  Theme.update_mode_palettes(c)  write {mode: {key: hex}} back into palette.json
  Theme.palette_clean()          palette.json holds no edits beyond what profile.json has
  Theme.triggers_clean()         auto-swatches/triggers.json (if any) matches profile.json's triggers

A Theme knows whether it has a palette pair (themes/<theme>/palette.json holds "light" and "dark",
as SPRITE's Light and Dimmed palettes) or a single palette (it holds "palette", as the NODE palette);
only this module reads that shape. It builds the profile and presets from the palette, extracts the
palette and the Auto-swatches triggers back from the profile (to a file, or in memory for the sync
checks), gives the colors to grade per mode, and names its live profile. A theme is a folder in
themes/ with a palette.json; its iTerm2 profile and presets live in iterm2/<theme>/. The live
location is computed from HOME at each call, so tests redirect it.
"""
import json
import plistlib
import sys
from pathlib import Path

DEFAULT = "sprite"
ROOT = Path(__file__).resolve().parents[2]  # the checkout: src/terminal_themes/theme.py
THEMES = ROOT / "themes"
ITERM2 = ROOT / "iterm2"
TRIGGERS = ROOT / "auto-swatches" / "triggers.json"
TRIGGER_KEYS = ("Triggers Use Interpolated Strings", "Enable Triggers in Interactive Apps", "Triggers")
TRIGGERS_NOTE = ("The Auto-swatches triggers, written into every theme's profile by iterm2/build.py. "
                 "Edit here, then ./sync.sh push <theme> for each theme; "
                 "./sync.sh pull brings edits made in iTerm2 Settings back here.")
PALETTE_NOTE = "Edit hex values here, then run ./sync.sh push THEME. Keys are iTerm2 color names."
PARENT_NAME = "Default"  # the parent profile, found by name: its GUID differs per Mac
MODES = ("Dark", "Light")
CHANNELS = ("Red Component", "Green Component", "Blue Component")


def to_hex(c):
    """An iTerm2 color (float components) as a hex code."""
    return "#%02X%02X%02X" % tuple(round(c[k] * 255) for k in CHANNELS)


def to_iterm(h):
    """A hex code as an iTerm2 color."""
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return {"Red Component": r, "Green Component": g, "Blue Component": b,
            "Alpha Component": 1.0, "Color Space": "sRGB"}


def _write_json(path, data):
    """Write JSON with LF line ends, as .gitattributes keeps them in the repo."""
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(data, indent=2) + "\n")


def names():
    return sorted(p.name for p in THEMES.iterdir() if (p / "palette.json").is_file())


def folders():
    """Every folder in themes/, palette.json or not, in name order: what install pushes."""
    return sorted(p.name for p in THEMES.iterdir() if p.is_dir() and not p.name.startswith("."))


def load(name):
    if not (THEMES / name / "palette.json").is_file():
        sys.exit(f"unknown theme {name!r}; themes: {' '.join(names())}")
    return Theme(name)


def _color_keys(p, suffix):
    keys = [k for k, v in p.items() if k.endswith(suffix) and isinstance(v, dict) and "Red Component" in v]
    return sorted(keys, key=lambda k: (not k.startswith("Ansi"), int(k.split()[1]) if k.startswith("Ansi") else 0, k))


class Theme:
    def __init__(self, name):
        self.name = name
        self.dir = THEMES / name
        self.iterm2_dir = ITERM2 / name
        self.profile_path = self.iterm2_dir / "profile.json"
        self._palette_path = self.dir / "palette.json"
        self.paired = "palette" not in self._palette()

    def live(self):
        """The live profile of this theme, from the current HOME: iTerm2's Dynamic Profile file."""
        return Path.home() / "Library/Application Support/iTerm2/DynamicProfiles" / f"{self.name}.json"

    def _palette(self):
        return json.loads(self._palette_path.read_text())

    def mode_palettes(self):
        """{"Dark": colors, "Light": colors} from palette.json; a single palette serves both modes."""
        return self._mode_palettes(self._palette())

    def update_mode_palettes(self, colors):
        """Write {mode: {key: hex}} into palette.json, leaving every other key as it is. A single
        palette takes both modes' colors, Dark last."""
        palette = self._palette()
        for mode, changes in colors.items():
            self._mode_palettes(palette)[mode].update(changes)
        _write_json(self._palette_path, palette)

    def _mode_palettes(self, palette):
        """{mode: colors} for each macOS mode; a single palette serves both."""
        if self.paired:
            return {mode: palette[mode.lower()] for mode in MODES}
        return {mode: palette["palette"] for mode in MODES}

    def _presets(self, palette):
        """{file name: colors}: <THEME>.itermcolors for a single palette, <THEME>-Dark/-Light for a pair."""
        upper = self.name.upper()
        if self.paired:
            return {f"{upper}-{mode}.itermcolors": palette[mode.lower()] for mode in MODES}
        return {f"{upper}.itermcolors": palette["palette"]}

    def build(self):
        """palette.json, the shared triggers and the parent profile's name -> profile.json and presets."""
        palette = self._palette()
        data = json.loads(self.profile_path.read_text())
        p = data["Profiles"][0]
        p["Use Separate Colors for Light and Dark Mode"] = True
        p.pop("Dynamic Profile Parent GUID", None)  # iTerm2 would prefer it over the name
        p["Dynamic Profile Parent Name"] = PARENT_NAME
        for mode, colors in self._mode_palettes(palette).items():
            for key, hexval in colors.items():
                p[f"{key} ({mode})"] = to_iterm(hexval)
                if mode == "Dark":
                    p[key] = to_iterm(hexval)  # unsuffixed keys mirror dark for older iTerm2
        if TRIGGERS.is_file():
            shared = json.loads(TRIGGERS.read_text())
            for key in TRIGGER_KEYS:
                p[key] = shared[key]
        _write_json(self.profile_path, data)
        presets = self._presets(palette)
        for fname, colors in presets.items():
            with open(self.iterm2_dir / fname, "wb") as f:
                plistlib.dump({k: to_iterm(v) for k, v in colors.items() if k != "Tab Color"}, f)
        print(f"built iterm2/{self.name}/profile.json and {', '.join(presets)} from palette.json")

    def extract(self, dest=None):
        """profile.json colors -> palette.json (or dest)."""
        dest = Path(dest) if dest else self._palette_path
        _write_json(dest, self.extracted_palette())
        print(f"extracted {dest} from iterm2/{self.name}/profile.json")

    def extracted_palette(self):
        """The palette.json that profile.json's colors give, keeping palette.json's note."""
        current = self._palette()
        p = json.loads(self.profile_path.read_text())["Profiles"][0]
        out = {"_note": current.get("_note", PALETTE_NOTE)}
        if self.paired:
            for mode in MODES:
                suffix = f" ({mode})"
                out[mode.lower()] = {k[:-len(suffix)]: to_hex(p[k]) for k in _color_keys(p, suffix)}
        else:
            # One palette in three copies: (Dark), (Light) and unsuffixed. An edit made in iTerm2
            # Settings changes one copy, so the copy that disagrees with the other two is the edit.
            colors = {}
            for k in _color_keys(p, " (Dark)"):
                base = k[:-len(" (Dark)")]
                dark, light, plain = (to_hex(p[x]) if x in p else None for x in (k, f"{base} (Light)", base))
                colors[base] = light if (dark == plain and light and light != dark) else dark
            out["palette"] = colors
        return out

    def palette_clean(self):
        """True when palette.json holds no edits beyond what profile.json already has; False
        when either file is missing or broken."""
        try:
            return self.extracted_palette() == self._palette()
        except (OSError, ValueError, KeyError):
            return False

    def triggers_clean(self):
        """True when auto-swatches/triggers.json, if there is one, matches profile.json's triggers;
        False when the profile has none or a file is broken."""
        if not TRIGGERS.is_file():
            return True
        try:
            extracted = self.extracted_triggers()
            return extracted is not None and extracted == json.loads(TRIGGERS.read_text())
        except (OSError, ValueError, KeyError):
            return False

    def extract_triggers(self, dest=None):
        """profile.json triggers -> auto-swatches/triggers.json (or dest); nothing if the profile has none."""
        dest = Path(dest) if dest else TRIGGERS
        out = self.extracted_triggers()
        if out is None:
            return
        _write_json(dest, out)
        print(f"extracted {dest} from iterm2/{self.name}/profile.json")

    def extracted_triggers(self):
        """The auto-swatches/triggers.json that profile.json's triggers give; None if it has none."""
        p = json.loads(self.profile_path.read_text())["Profiles"][0]
        if not all(k in p for k in TRIGGER_KEYS):
            return None
        out = {"_note": TRIGGERS_NOTE}
        out.update({k: p[k] for k in TRIGGER_KEYS})
        return out

    def modes(self, profile):
        """[(title, {color name: hex})] to grade in a profile: Dark and Light for a palette pair,
        one "<THEME> palette" entry for a single palette."""
        def colors(mode):
            suffix = f" ({mode})"
            return {k[:-len(suffix)]: to_hex(v) for k, v in profile.items() if k.endswith(suffix) and isinstance(v, dict)}
        if self.paired:
            return [(mode, colors(mode)) for mode in MODES]
        return [(f"{self.name.upper()} palette", colors("Dark"))]
