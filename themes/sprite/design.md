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
  - Tab color: the old charcoal `#464B46`, so the tab matches the dark chrome.
- **ANSI hues** stay muted, desaturated toward gray-green, with red still reading as red.
- **Bright black** (ANSI 8) is dim text: comments, autosuggestions, agent hints. It stays at 3:1 on purpose, so it reads as secondary.
- **ANSI 0, 7, 15** are background-ish by convention and have no contrast target.
- **The Claude Code theme** (`claude-code/terminal.json`, shared by every theme) draws text in ANSI colors that read on these light backgrounds; it avoids ANSI 0, 7 and 15 for text. One known limit: the sent-message band (`userMessageBackground`) is ANSI 0 to suit PHOSPHOR and NODE, so on SPRITE the sent message is yellow text on a dark band at 1.85:1 (Light) and 1.61:1 (Dimmed), below target. See `docs/decisions.md`, 2026-10-31.

## Chrome

The window theme is **Automatic**: the title bar, tab bar, and toolbelt use macOS's own colors, dark gray in Dark mode and light in Light mode. The toolbelt has no color setting of its own. Under the Minimal theme all chrome copies the terminal background instead, which made it light in both modes; that is why Minimal was dropped. The tab color is the one chrome color the profile controls.

## Contrast targets

These targets are shared by every theme; other themes' design docs point here. WCAG 2.x ratios, checked by `tools/contrast.py <theme>`:

| Item | Target |
|---|---|
| Foreground, bold, link, ANSI 1–6 and 9–14 | 4.5 (AA) |
| Selected text on selection, cursor text on cursor | 4.5 |
| Bright black (dim text), cursor block | 3.0 |
| Starship panels (`fg:` on `bg:` in the theme's `starship.toml`) | 4.5 |
| ANSI 7 and 15, only on a dark background (where they are text, not surfaces) | 4.5 |

The profile's 1% transparency with blur barely shifts the background; ratios assume an opaque one.

## Cursor

The cursor blinks on both platforms. iTerm2 sets it in the profile (`Blinking Cursor` true); its block shape comes from the parent profile. Windows Terminal has no per-profile blink setting, so on Windows the cursor follows the system's cursor blink setting.

## Fonts

| Use | Font | Why |
|---|---|---|
| Text | Share Tech Mono 18 | Squared techno monospace; the closest match to the screen's wide capitals. It has a single weight, so `Use Bold Font` is off and bold text uses the brighter bold color. |
| Icons and other non-ASCII | JetBrains Mono Nerd Font Mono 14 | Share Tech Mono has no Nerd Font glyphs. iTerm2's non-ASCII font fills them in. |

The non-ASCII font is 14 while text is 18; raise it in [`iterm2/sprite/profile.json`](../../iterm2/sprite/profile.json) if icons look small next to text. Ligatures are on. Hack and Iosevka Nerd Fonts are also installed if a swap is wanted.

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

Set by `install.sh`, apply to every profile: Automatic theme (`TabStyleWithAutomaticOption = 4`; see Chrome above), margins 14 px sides and 10 px top and bottom, PHOSPHOR as the default profile (SPRITE is picked per window). Each theme's profile inherits from the parent profile, the Mac's own profile named "Default", through `Dynamic Profile Parent Name`, so it finds that profile on any Mac (its GUID differs per Mac); where no profile has that name, iTerm2 uses the default profile as the parent. `iterm2/build.py` writes the name and drops any `Dynamic Profile Parent GUID`, which iTerm2 would prefer over the name, so a push or pull never brings the GUID back.

## Windows

On Windows the theme is a Windows Terminal profile, `windows-terminal/sprite/profile.json`, with two color schemes built from `palette.json`: `SPRITE Light` (Light palette) and `SPRITE Dimmed` (Dimmed palette). `install.sh` sets Windows Terminal's global `theme` to `system` once, so the scheme and the chrome follow Windows' light or dark mode, as Automatic does on macOS. What Windows Terminal cannot match:

- **One font size.** Share Tech Mono and the icon font JetBrains Mono Nerd Font Mono share one size, 18 (`font.size`); there is no separate non-ASCII size of 14. Icons and the panel edges (Windows Terminal draws Powerline glyphs itself) are checked on the PC.
- **No per-profile cursor blink.** The cursor follows Windows' cursor blink setting (see Cursor).
- **No auto-swatches.** Only on-demand swatches (`hexswatch`); issue #25 keeps auto-swatches on Windows for later.
- **Palette keys with no slot** in Windows Terminal's 20 scheme keys, which the build lists: Bold, Link, Cursor Text, Selected Text, Badge and Cursor Guide colors, and the Light palette's tab color (the profile has one `tabColor`, the Dimmed palette's `#464B46`). Bold text in the default color, link text, the text under the cursor and selected text therefore get Windows Terminal's own colors, not the palette's.
- **The sent-message band** in Claude Code reads at 1.85:1 and 1.61:1 on both platforms (see Palette); the Claude Code theme is shared.
