# SPRITE design

## Source

The Otacon photo-upload screen in *Metal Gear Solid 2* ("SPRITE Ver.2.21", "PHOTO VIEWER"). Reference: [`sprite-reference.png`](sprite-reference.png).

What the screen gives the theme:

| Screen element | Look | Theme role |
|---|---|---|
| Dialog box ("I'm sorry -- you need to take another one.") | charcoal gray, light gray text | dark-mode background and text |
| Outer frame | pale gray-green | light-mode background |
| Panels and frame | sage `#8C9585` | tab color, selection, prompt directory and clock blocks |
| Sidebar ("SPRITE Ver.2.21") | black, white spaced capitals | prompt `SPRITE` tag |
| Outlines | thin dark olive | light-mode text, text on sage |
| Otacon's tie | teal | cyan accents |

The overall mood is a muted early-2000s PS2 UI: every hue is desaturated toward gray-green.

## Palette

Values live in `../iterm2/palette.json`; ratios come from `../tools/contrast.py`. This section holds the reasons, which neither file can show.

- **Dark background `#464B46`** sits halfway between the screenshot's charcoal `#4F544F` and a deeper `#3D413D`. The pure source color left text at 5.35:1 and most ANSI colors failing; the deeper one felt too contrasty. This is a deliberate middle.
- **Light background `#C9CFC2`** is the pale outer frame, with dark olive `#1E211D` text (about 10:1).
- **ANSI hues** keep one family across modes. Dark mode lightens them; light mode darkens them. Red, blue and magenta carry a small saturation boost so red still reads as red, not salmon.
- **Bright** variants sit a step above normal (about 5.5:1 against 4.5:1 in dark mode) so the two stay distinguishable.
- **Bright black** (ANSI 8) is dim text: comments, autosuggestions, agent hints. It stays at 3:1 on purpose, so it reads as secondary.
- **ANSI 0, 7, 15** are background-ish by convention (ANSI 0 is darker than the dark background) and have no contrast target.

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
