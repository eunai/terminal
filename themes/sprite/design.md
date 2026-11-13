# SPRITE design

## Source

The Otacon photo-upload screen in *Metal Gear Solid 2* ("SPRITE Ver.2.21", "PHOTO VIEWER"). Reference: [`sprite-reference.png`](sprite-reference.png).

What the screen gives the theme:

| Screen element | Look | Theme role |
|---|---|---|
| Outer frame | pale gray-green | background (Light palette; the Dimmed palette is the same at 85% brightness) |
| Panels and frame | sage `#8C9585` | tab color, selection, prompt directory and clock blocks |
| Sidebar ("SPRITE Ver.2.21") | black, white spaced capitals | prompt `SPRITE` tag |
| Outlines | thin dark olive | light-mode text, text on sage |
| Otacon's tie | teal | cyan accents |

The overall mood is a muted early-2000s PS2 UI: every hue is desaturated toward gray-green.

## Palette

Values live in [`palette.json`](palette.json); ratios come from `python3 tools/contrast.py sprite`. This section holds the reasons, which neither file can show.

Terms (Light palette, Dimmed palette, Surface color, Dim text) are defined in [`GLOSSARY.md`](../../GLOSSARY.md). In `palette.json` the Light palette is `light` and the Dimmed palette is `dark`, because iTerm2 keys them by macOS mode.

- **The Light palette is the master.** Background `#C9CFC2` is the pale outer frame, with dark olive `#1E211D` text (about 10:1). Normal ANSI colors sit at about 5.5:1 and bright ones at 4.5:1, so the two stay distinguishable.
- **The Dimmed palette is the Light palette at 85% brightness**, not a dark theme. Derive it from `light` this way:
  - Background, selection, cursor guide, badge, ANSI 7 and 15: light × 0.85 in RGB.
  - Selected text: `#0B0C0B`, to stay above 4.5 on the darker selection.
  - Text, bold, cursor: unchanged from light.
  - Normal ANSI: darken, hue kept, until 4.5:1.
  - Bright ANSI: add 0.15 HLS saturation, then darken until 4.5:1. At 85% there is little room for a contrast step between normal and bright, so brights differ by vividness instead.
  - Dim text: darken until 3:1.
  - Tab color: the old charcoal `#464B46`.
- **ANSI hues** stay muted, desaturated toward gray-green, with red still reading as red.
- **Bright black** (ANSI 8) is dim text: comments, autosuggestions, agent hints. It stays at 3:1 on purpose, so it reads as secondary.
- **ANSI 0, 7, 15** are background-ish by convention and have no contrast target.
- **The Claude Code theme** (`claude-code/terminal.json`, shared by every theme) draws text in ANSI colors that read on these light backgrounds; it avoids ANSI 0, 7 and 15 for text. One known limit: the sent-message band (`userMessageBackground`) is ANSI 0 to suit PHOSPHOR and NODE, so on SPRITE the sent message is yellow text on a dark band at 1.85:1 (Light) and 1.61:1 (Dimmed), below target. See `docs/decisions.md`, 2026-10-31.

## Chrome

The window theme is **Minimal**: the title bar, tab bar, and toolbelt take the terminal background of the active tab's theme, so the whole window has one look and changes with the tab. SPRITE's chrome is therefore light in both macOS modes. That cost was once the reason for the Automatic window theme, under which the chrome follows the macOS appearance; the owner now accepts it. The toolbelt has no color setting of its own. The tab color is the one chrome color the profile controls.

## Contrast targets

These targets are shared by every theme; other themes' design docs point here. WCAG 2.x ratios, checked by `tools/contrast.py <theme>`:

| Item | Target |
|---|---|
| Foreground, bold, link, ANSI 1–6 and 9–14 | 4.5 (AA) |
| Selected text on selection, cursor text on cursor | 4.5 |
| Bright black (dim text), cursor block | 3.0 |
| Starship panels (`fg:` on `bg:` in the theme's `starship.toml`) | 4.5 |
| ANSI 7 and 15, only on a dark background (where they are text, not surfaces) | 4.5 |

The profile is opaque (transparency 0, blur off), so the background on screen is the palette's color and the ratios are the ones you see.

## Cursor

The cursor blinks: iTerm2 sets it in the profile (`Blinking Cursor` true); its block shape comes from the parent profile.

## Status bar

The profile shows the status bar every theme shares: git and a fixed spacer. Its text colors are not palette colors: iTerm2's auto-rainbow, set to Automatic in the layout (`auto-rainbow style` 3), writes its own colors into it. The layout is a copy of NODE's; change it in all four profiles at once.

## Window and keys

Shared by every theme: no transparency and no blur, so the background is the palette's color exactly, and the left Option key sends `Esc+` (`Option Key Sends` 2), so Option with a letter reaches Bash as Meta (Option+B and Option+F move by word) in every window.

## Fonts

| Use | Font | Why |
|---|---|---|
| Text | Share Tech Mono 14 | Squared techno monospace; the closest match to the screen's wide capitals. It has a single weight, so `Use Bold Font` is off and bold text uses the brighter bold color. |
| Icons and other non-ASCII | JetBrains Mono Nerd Font Mono 10 | Share Tech Mono has no Nerd Font glyphs. iTerm2's non-ASCII font fills them in. |

Every theme uses these two fonts at these sizes. 14 is the size the owner reached in every window with four presses of Cmd+- from the earlier 18, so a new window now opens at it; the non-ASCII font keeps its 4 pt gap below the text (see [the font size research](../../docs/research/20261111_0916-default-profile-inheritance-and-font-size/README.md)). Raise the non-ASCII font in [`iterm2/sprite/profile.json`](../../iterm2/sprite/profile.json) if icons look small next to text. Ligatures are on. Hack and Iosevka Nerd Fonts are also installed if a swap is wanted.

## Prompt

Two lines, square-edged blocks, no powerline arrows (the screen is all rectangles):

```
 SPRITE   …/lockpaw    main ⇡    v3.14   TOOK 14s                18:13
I'm sorry -- you need to take another one. [1]
▸
```

- Line 1: black `SPRITE` tag, sage directory block, charcoal panels for git and language versions, `TOOK` duration over 2 s, sage clock on the right.
- The Otacon line appears only after a failed command, with the exit code.
- `▸` is green on success, red on failure.
- Panels use fixed hex and look the same in both modes. Items drawn on the terminal background use ANSI names so the terminal app's light/dark swap recolors them.

## iTerm2 global settings

iTerm2's app settings apply to every profile and are set by hand in iTerm2's Settings window, as [the manual setup guide](../../docs/manual-setup.md) says: the Minimal window theme (`TabStyleWithAutomaticOption = 5`; see Chrome above), the margins and the other settings in the reference settings ([`iterm2/reference/app-settings.json`](../../iterm2/reference/app-settings.json), explained in [the list of changed settings](../../docs/changed-settings.md)), and NODE as the default profile (SPRITE is picked per window). Each theme's profile inherits from the parent profile, the Mac's own profile named "Default", through `Dynamic Profile Parent Name`, so it finds that profile on any Mac (its GUID differs per Mac); where no profile has that name, the theme inherits nothing and takes iTerm2's built-in values for every setting it leaves out. `iterm2/build.py` writes the name and drops any `Dynamic Profile Parent GUID`, which iTerm2 would prefer over the name, so a push or pull never brings the GUID back.
