# PHOSPHOR design

## Source

Amber phosphor screens, two sources with equal weight:

- **The Pip-Boy in *Fallout: New Vegas*** in its default amber HUD color: [`phosphor-pipboy.jpg`](phosphor-pipboy.jpg), the STATS › Status › EFF screen. The device in this shot is the "Pimp-Boy 3 Billion" variant; the screen is the standard amber Pip-Boy UI. Screenshot © Bethesda Softworks, from the [Fallout Wiki](https://fallout.fandom.com/wiki/File:Talk_image_Lucky_38_snowglobe_pip-boy.jpg).
- **A 1980s amber monochrome CRT**: [`phosphor-crt.jpg`](phosphor-crt.jpg), the IBM 5155 Portable PC on the IBM BASIC start screen (1981). Photo by Hubert Berberich (HubiB), [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/), from [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:IBM-portable-PC-09.jpg); scaled down to 2000 px wide, otherwise unchanged.

The early Bloomberg Terminal, with its amber text on black, is the third reference in spirit. Wikimedia Commons has no free photo of its screen, so the repo holds none.

What the screens give the theme:

| Screen element | Look | Theme role |
|---|---|---|
| Phosphor text (both sources) | amber, P3 phosphor about `#FFB000` | foreground, ANSI 7, cursor, prompt labels |
| Brightest strokes, the Pip-Boy's headings | paler, hotter amber | bold, ANSI 15, prompt values |
| Pip-Boy glass, dark CRT tube | warm brown-black | background |
| Pip-Boy highlight box, the CRT's reverse-video key bar | amber block with dark text | selection, the PHOSPHOR panel |
| Pip-Boy frame lines, dim phosphor | dark amber | dim text, tab color, badge |
| Phosphor flicker | — | blinking cursor |

The mood is a warm, one-hue glow. Other hues exist only so diffs, errors and file listings stay readable.

## Palette

Values live in [`palette.json`](palette.json); ratios come from `python3 tools/contrast.py phosphor`. This section holds the reasons. Terms (Single palette, Surface color, Dim text, Label, Panel, Failure line) are defined in [`GLOSSARY.md`](../../GLOSSARY.md).

- **One palette for both macOS modes**, as NODE: `palette.json` holds a single `palette`, written to the ` (Light)`, ` (Dark)` and unsuffixed keys.
- **Background `#120D06`**: a warm near-black, the lit glass of the Pip-Boy rather than an off tube. The IBM photo's glass is a lighter maroon (about `#3B1C15`); that is too light for long text.
- **Foreground `#FFB000`** (10.6:1): the usual value for P3 amber phosphor. The sampled photos read a little yellower (`#D9A145`–`#ECC333`) because cameras clip phosphor glow; the person chose CRT amber over the Pip-Boy's `#FFB642`.
- **Bold `#FFD27A`** (13.6:1): the hotter core of a phosphor stroke. Share Tech Mono has one weight, so bold shows as this color.
- **Cursor `#FFB000`**, a **blinking** block with cursor text `#120D06`: the CRT's cursor, and the one nod to flicker. The block shape comes from the parent profile: iTerm2 dropped `Cursor Type` from the profile because it equals the parent's value. No scanlines or background image: iTerm2 has no CRT shader, and the person chose blink only.
- **Selection `#E6A000`** with selected text `#000000` (9.4:1; a Settings edit, was `#120D06`): inverse amber, like the Pip-Boy's highlight box. A little darker than the foreground so a selection reads as a bar, not as the cursor.
- **ANSI hues** are tinted 12% toward amber and kept muted (normals at 6–7:1, brights at 8–9.5:1), so they stay apart and still read as their hue.
- **ANSI red `#F5341C` and bright red `#FF5A3D`**: an orange-red, the most saturated color, so errors are what glows hardest (5.0 and 6.3).
- **ANSI 7 `#FFB000` and 15 `#FFD27A`** equal foreground and bold; on a dark background they are text colors, graded at 4.5. The prompt draws labels in them.
- **Bright black `#7A5C2E`** (3.1:1): dim text, a dark amber.
- **ANSI 0 `#000000`**: darker than the background, no target (a Settings edit, was `#0A0703`).
- **Cursor guide `#1E160A`**, **badge `#3A2A12`**, **tab color `#2E2210`**: dark amber-brown surfaces, like the Pip-Boy's frame.
- **Link `#9DAEC2`**: a muted blue, the same as bright blue, so links stand apart from amber text.

Contrast targets are shared by every theme and live in [SPRITE's design doc](../sprite/design.md#contrast-targets).

## Cursor and fonts

- Cursor: a blinking block (`Blinking Cursor` true; the block shape comes from the parent profile), amber with dark text under it.
- Fonts as every theme: Share Tech Mono 14 for text, JetBrains Mono Nerd Font Mono 10 for icons and other non-ASCII (SPRITE's design doc says why 14). The Pip-Boy's own font, Monofonto, is not on Homebrew; the person chose Share Tech Mono.
- Status bar: git and a fixed spacer, the layout every theme shares (NODE's). Its text colors are not palette colors: iTerm2's auto-rainbow, set to Automatic in the layout, writes its own colors into it.
- Window and keys as every theme: no transparency, no blur, the left Option key sends `Esc+`.
- Every other setting (keyboard map, ligatures, inherited parent profile) started from NODE's profile; Settings edits made later are kept, so the two may differ.

## Prompt

Two lines of labels on the terminal background, with one panel for the theme tag:

```
 PHOSPHOR   DIR : …/lockpaw  BRANCH : main ⇡  TOOK 14s                  18:13
!!! WARNING: LOCKOUT IMMINENT !!! [1]
▮
```

- `PHOSPHOR` is the only panel: `#120D06` on `#FFB000`, like the Pip-Boy's highlighted item. Its fixed hex is the one exception to ANSI names; `contrast.py` grades it.
- Labels as NODE: name and colon in `white` (ANSI 7, amber), value in `bright-white` (ANSI 15, pale amber). Git state is `green`. `TOOK` appears for commands over 2 s; the clock sits on the right in `white`.
- The failure line appears only after a failed command, in `red`, with the exit code: the RobCo terminal hacking warning from *Fallout*.
- `▮` is amber on success and red on failure.
- `bash/bashrc` loads this config (`themes/phosphor/starship.toml`) when `ITERM_PROFILE` is `PHOSPHOR` (iTerm2), once per shell. PHOSPHOR is the default profile, so `~/.config/starship.toml` links here too: a shell outside any theme's window (no profile name, or another profile) also gets this prompt.
