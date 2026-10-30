# SPRITE design

## Source

The Otacon photo-upload screen in *Metal Gear Solid 2* ("SPRITE Ver.2.21", "PHOTO VIEWER"). Reference: [`sprite-reference.png`](sprite-reference.png).

What the screen gives the theme:

| Screen element | Look | Theme role |
|---|---|---|
| Outer frame | pale gray-green | background (light mode; dark mode is the same at 90% brightness) |
| Panels and frame | sage `#8C9585` | tab color, selection, prompt directory and clock blocks |
| Sidebar ("SPRITE Ver.2.21") | black, white spaced capitals | prompt `SPRITE` tag |
| Outlines | thin dark olive | light-mode text, text on sage |
| Otacon's tie | teal | cyan accents |

The overall mood is a muted early-2000s PS2 UI: every hue is desaturated toward gray-green.

## Palette

Values live in `../iterm2/palette.json`; ratios come from `../tools/contrast.py`. This section holds the reasons, which neither file can show.

- **Light is the master palette.** Background `#C9CFC2` is the pale outer frame, with dark olive `#1E211D` text (about 10:1).
- **Dark mode is light at 90% brightness**, not a dark theme. Its background and surface colors (selection, tab, cursor guide, ANSI 7 and 15) are the light values × 0.90 in RGB. Text keeps the light colors. Each ANSI color is darkened, hue kept, just enough to hold the same target it has in light mode. Selected text moves to `#0B0C0B` to stay above 4.5 on the darker selection. To change the look, edit `light` first, then re-derive `dark` by this rule.
- **ANSI hues** stay muted, desaturated toward gray-green, with red still reading as red.
- **Normal and bright** ANSI colors sit at about 5.5:1 and 4.5:1, so the two stay distinguishable.
- **Bright black** (ANSI 8) is dim text: comments, autosuggestions, agent hints. It stays at 3:1 on purpose, so it reads as secondary.
- **ANSI 0, 7, 15** are background-ish by convention and have no contrast target.
- **Pair with a light Claude Code theme** in both macOS modes; both backgrounds are light.

## Contrast targets

WCAG 2.x ratios, checked by `tools/contrast.py`:

| Item | Target |
|---|---|
| Foreground, bold, link, ANSI 1–6 and 9–14 | 4.5 (AA) |
| Selected text on selection, cursor text on cursor | 4.5 |
| Bright black (dim text), cursor block | 3.0 |
| Starship panels (`fg:` on `bg:` in `starship.toml`) | 4.5 |

The profile's 1% transparency with blur barely shifts the background; ratios assume an opaque one.

## Fonts

| Use | Font | Why |
|---|---|---|
| Text | Share Tech Mono 18 | Squared techno monospace; the closest match to the screen's wide capitals. It has a single weight, so `Use Bold Font` is off and bold text uses the brighter bold color. |
| Icons and other non-ASCII | JetBrains Mono Nerd Font Mono 14 | Share Tech Mono has no Nerd Font glyphs. iTerm2's non-ASCII font fills them in. |

The non-ASCII font is 14 while text is 18; raise it in `iterm2/sprite.json` if icons look small next to text. Ligatures are on. Hack and Iosevka Nerd Fonts are also installed if a swap is wanted.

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
- Panels use fixed hex and look the same in both modes. Items drawn on the terminal background use ANSI names so iTerm2's light/dark swap recolors them.

## iTerm2 global settings

Set by `install.sh`, apply to every profile: Minimal theme (`TabStyleWithAutomaticOption = 5`), margins 14 px sides and 10 px top and bottom, SPRITE as default profile. The profile inherits from this Mac's original profile through `Dynamic Profile Parent GUID`; on another Mac iTerm2 falls back to its own default for anything SPRITE leaves unset.
