# SURAMAR design

## Source

The city of Suramar at dusk in *World of Warcraft: Legion*. SURAMAR is the first theme taken from a game scene (a place in a game world) rather than from a screen; see the 2026-11-08 entry in [`docs/decisions.md`](../../docs/decisions.md). Four reference screenshots sit beside this file:

- [`dusk-city.png`](dusk-city.png): the city under a starry violet sky, a sunset band on the horizon and the fel-green beam rising from the Nighthold.
- [`nighthold.png`](nighthold.png): the Nighthold's cobalt glowing domes, teal gem insets and the beam up close.
- [`dusk-terrace.png`](dusk-terrace.png): lavender stone, celadon dome glass and violet trees against an orange dusk.
- [`countryside.png`](countryside.png): the crimson and orange autumn trees of the countryside.

Screenshots © Blizzard Entertainment.

What the scene gives the theme:

| Scene element | Look | Theme role |
|---|---|---|
| Dusk night sky | indigo-slate, the measured sky hue | background |
| Night sky at the zenith | deep indigo | ANSI 0, cursor text, selected text, the tag's text |
| Nightborne stone | lavender-white | foreground, ANSI 7 and 15, bold, prompt labels |
| The beam over the Nighthold | fel green | ANSI 2 and 10, cursor, the SURAMAR panel (the signature color) |
| Autumn trees | crimson | ANSI 1 and 9 |
| Sunset on the horizon | orange-peach | ANSI 3 and 11 |
| Nighthold domes | cobalt | ANSI 4 and 12, links |
| Dome tops | pink-magenta | ANSI 5 and 13 |
| Gem insets, celadon glass | teal | ANSI 6 and 14 |
| Lit dome canopy | periwinkle | selection |
| Stone in shadow | muted lavender-gray | dim text |

## Palette

Values live in [`palette.json`](palette.json); ratios come from `python3 tools/contrast.py suramar`. This section holds the reasons. Terms (Single palette, Surface color, Dim text, Label, Panel, Failure line) are defined in [`GLOSSARY.md`](../../GLOSSARY.md).

- **One palette for both macOS modes**, as NODE and PHOSPHOR: `palette.json` holds a single `palette`, written to the ` (Light)`, ` (Dark)` and unsuffixed keys.
- **Background `#282E57`** (luminance 0.031, L\*20, C\*28, hue 292): the dusk sky, a mid-dark indigo-slate taken from the Nighthold screenshot's sky median (the dusk screenshots' sky medians are `#3A4179`, `#272E57`, `#343B5C`). It is clearly lighter than NODE's and PHOSPHOR's near-black backgrounds but below `contrast.py`'s dark cutoff (0.18), so ANSI 7 and 15 are graded as text.
- **Foreground `#DCD6EE`** (9.2:1): lavender-white stone. **Bold `#F6F3FC`** (11.8:1): the same stone in full light; Share Tech Mono has one weight, so bold shows as this color.
- **Accents are lifted.** On a mid-dark background a color needs a luminance of about 0.33 to reach 4.5:1, so every accent sits much lighter than NODE's. Red, blue and magenta are dark hues and cannot stay fully saturated at that lightness. On the first, lighter background they went pastel; on this darker one they are re-saturated toward the screenshots, keeping each slot's hue: lightness was lowered from L\*74 to L\*65, where they read at about 4.8:1, and chroma raised to the sRGB limit at that lightness (red C\* 40 to 59, blue 41 to 56, magenta 50 to 76). Their brights are the same hues at L\*72, again at the sRGB chroma limit (about 6.0:1). Normal colors sit at 4.8–7.7:1, brights at 6.0–9.4:1.
- **ANSI red `#FF6D87`, bright `#FF8F9F`**: the crimson trees, lifted to a rose-crimson.
- **ANSI green `#6EE04A`, bright `#9BF07A`**: fel green, the signature color, also the cursor and the prompt tag.
- **ANSI yellow `#FFA266`, bright `#FFC79E`**: the sunset's orange-peach. Claude Code draws sent messages in `yellow` on the `ansi:black` band, where it reads at 9.2:1.
- **ANSI blue `#729AFF`, bright `#94AEFF`**: the cobalt domes. Bright blue is also the link color.
- **ANSI magenta `#FF5FCD`, bright `#FF87D5`**: the pink-magenta dome tops.
- **ANSI cyan `#2ED6C0`, bright `#7CEEDE`**: the teal gems and celadon glass.
- **ANSI 7 `#DCD6EE` and 15 `#F6F3FC`** equal foreground and bold; on a dark background they are text colors, graded at 4.5. The prompt draws labels in them.
- **Bright black `#9A94B4`** (4.5:1): dim text, stone in shadow, still clearly quieter than the foreground.
- **ANSI 0 `#0A1431`** (L\*7, hue 290): the deep night indigo at the zenith, darker than the background (1.4:1; L\*10 left only 1.3:1), so Claude Code's `ansi:black` sent-message band shows as a darker strip. No target.
- **Cursor `#6EE04A`**, a **blinking** block with cursor text `#0A1431` (10.7:1): the beam, the one bright point.
- **Selection `#9AA2F5`** with selected text `#0A1431` (7.7:1): periwinkle, the lit dome canopy.
- **Cursor guide `#313662`**, **badge `#3D4375`**, **tab color `#1B2247`**: indigo surfaces near the background, at its hue: the guide and badge a little lighter, the tab a little darker.

Contrast targets are shared by every theme and live in [SPRITE's design doc](../sprite/design.md#contrast-targets).

## Cursor and fonts

- Cursor: a blinking block (`Blinking Cursor` true; the block shape comes from the parent profile), fel green with night indigo under it.
- Fonts as every theme: Share Tech Mono 14 for text, JetBrains Mono Nerd Font Mono 10 for icons and other non-ASCII (SPRITE's design doc says why 14).
- Status bar: git and a fixed spacer, the layout every theme shares (NODE's). Its text colors are not palette colors: iTerm2's auto-rainbow, set to Automatic in the layout, writes its own colors into it.
- Window and keys as every theme: no transparency, no blur, the left Option key sends `Esc+`.
- Every other setting (keyboard map, ligatures, parent profile) started from PHOSPHOR's profile.

## Prompt

Two lines of labels on the terminal background, with one panel for the theme tag:

```
 SURAMAR   dir …/lockpaw · branch main ⇡ · took 14s                  18:13
The Nightwell falters [1]
󰽥
```

- `SURAMAR` is the only panel: night indigo `#0A1431` on fel green `#6EE04A` (10.7:1), the beam's single bright point. Its fixed hex is the one exception to ANSI names; `contrast.py` grades it.
- Labels are short lowercase words (`dir`, `branch`, `took`) in `white` (ANSI 7, lavender stone), values in `bright-white` (ANSI 15), parts separated by `·` in `bright-black`. Git state is `green`. `took` appears for commands over 2 s; the clock sits on the right in `white`.
- The failure line appears only after a failed command, in `red`, with the exit code: the Nightwell, the source of Suramar's power, falters.
- The prompt character is the **Nerd Font crescent** (`nf-md-moon_waning_crescent`, U+F0F65), the Nightborne moon: `green` on success, `red` on failure. The spec first chose `☾` (U+263E), but neither Share Tech Mono nor JetBrains Mono Nerd Font Mono has that glyph, so iTerm2 would draw it from a proportional fallback font (Apple Symbols). The Nerd Font crescent is in the Mono font, one cell wide, so the cursor never overlaps it.
- `bash/bashrc` loads this config (`themes/suramar/starship.toml`) when `ITERM_PROFILE` is `SURAMAR` (iTerm2), once per shell.
