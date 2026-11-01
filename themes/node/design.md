# NODE design

## Source

The Name Entry screen Raiden fills in at a Node in *Metal Gear Solid 2* ("Not 'Nerd' — Node"). Primary reference: [`node-reference.jpg`](node-reference.jpg). Secondary: the Options menu, [`node-options.png`](node-options.png), and the wallpaper, [`node-wallpaper.jpg`](node-wallpaper.jpg). Where they disagree, Name Entry wins.

What the screen gives the theme:

| Screen element | Look | Theme role |
|---|---|---|
| Panel behind the form | near-black with a dark green haze | background, lifted a little from black |
| Labels (`BIRTHDAY :`, `NATIONALITY :`) | pale gray-green spaced capitals | foreground, ANSI 7, prompt label names |
| Selected row (`CODENAME :`) and its `■` marker | brighter near-white | bold, ANSI 15, prompt values |
| CODENAME input field | green block | cursor, prompt `■` and success `▮` |
| Molecule drawings | glowing red | ANSI red and bright red only |
| Frame and left strip | dark gray-green | tab color, selection, cursor guide |

The mood is the same muted PS2 UI as SPRITE, inverted: dark background, gray-green text, and one loud color, red.

## Palette

Values live in [`palette.json`](palette.json); ratios come from `python3 tools/contrast.py node`. This section holds the reasons, which neither file can show. Terms (NODE palette, Surface color, Dim text, Label, Failure line) are defined in [`GLOSSARY.md`](../../GLOSSARY.md).

- **One palette for both macOS modes.** `palette.json` holds a single `palette`; the build writes it to the ` (Light)`, ` (Dark)` and unsuffixed keys, so NODE looks the same whatever the macOS appearance.
- **Background `#141A16`**: the panel's dark green haze, lifted from the screenshot's near-black so it reads as a surface rather than a hole and text stays comfortable.
- **Foreground `#AEBAAF`** (8.8:1): the pale gray-green of the labels, sampled at about `#B0BCB1`.
- **Bold `#DDE6DF`** (13.8:1): the brighter near-white of the selected row. Share Tech Mono has one weight, so bold shows as this color.
- **Cursor `#5FB27D`**, cursor text `#141A16` (6.9:1): the CODENAME input field's green block, with the background color under it.
- **ANSI red `#F23F4C` and bright red `#FF5A66`**: the wallpaper's glowing molecule red (about `#E31534`), lifted only enough for 4.5:1 (4.7 and 5.8). No other color is this saturated, so errors are what glows.
- **Other ANSI hues** are muted toward gray-green (HLS saturation 0.13–0.33): normals at 6–7:1, brights at 8–9:1, so the two stay apart. Green `#6FAE84` sits near the cursor's hue so success markers match it.
- **ANSI 7 `#AEBAAF` and 15 `#DDE6DF`** equal foreground and bold. On a dark background they are text colors, not surfaces, so `contrast.py` grades them at 4.5; the prompt draws labels in them.
- **Bright black `#5F6B62`** (3.2:1): dim text, as in SPRITE.
- **ANSI 0 `#0A0D0B`**: darker than the background, no target.
- **Selection `#33443A`** with selected text `#DDE6DF` (8.1:1), **cursor guide `#1E2620`**, **badge `#3A463D`**: dark gray-green surfaces from the frame.
- **Tab color `#2C332E`**: the frame's dark gray-green, close to macOS's dark chrome.
- **Link `#86A3B5`**: a muted blue, like ANSI blue.

Contrast targets are shared by every theme and live in [SPRITE's design doc](../sprite/design.md#contrast-targets). NODE has no panels, so it has no panel section.

## Cursor and fonts

- Cursor: a blinking block (`Cursor Type` 2, `Blinking Cursor` true), green with dark text under it, like the CODENAME input field. It blinks on both platforms: Windows Terminal has no per-profile blink setting, so on Windows it follows the system's cursor blink setting.
- Fonts as SPRITE: Share Tech Mono 18 for text, JetBrains Mono Nerd Font Mono 14 for icons and other non-ASCII. Its wide squared capitals are close to the screen's lettering too.
- Every other setting (transparency, blur, keyboard map, ligatures, inherited parent profile) matches SPRITE's profile.

## Prompt

Two lines of labels on the terminal background, no panels:

```
■ NODE  DIR : …/lockpaw  BRANCH : main ⇡  TOOK 14s                  18:13
Not 'Nerd' -- Node. [1]
▮
```

- Line 1: green `■` and the bright `NODE` tag (the selected row's marker and text), then labels: a spaced capital name and colon in `white` (ANSI 7, the pale labels), the value in `bright-white` (ANSI 15, the selected row). Git state is `green`. `TOOK` appears for commands over 2 s; the clock sits on the right in `white`.
- The Colonel's failure line appears only after a failed command, in `red`, with the exit code.
- `▮` is green on success and red on failure, a small copy of the green input block.
- Every color is an ANSI name; there are no `bg:` panels and no fixed hex, so the prompt follows `palette.json`.
- Language-version modules are left out: they read as panels in SPRITE and did not fit as labels.
- `bash/bashrc` loads this config (`themes/node/starship.toml`) when `ITERM_PROFILE` is `NODE` (iTerm2) or `WT_PROFILE_ID` is `NODE_WT_GUID` from `install.sh` (Windows Terminal), once per shell.

## Windows

On Windows the theme is a Windows Terminal profile, `windows-terminal/node/profile.json`, with one color scheme, `NODE`, built from `palette.json` and named for both light and dark mode. What Windows Terminal cannot match:

- **One font size.** Share Tech Mono and JetBrains Mono Nerd Font Mono share one size, 18 (`font.size`); there is no separate icon size of 14.
- **No per-profile cursor blink.** The cursor follows Windows' cursor blink setting (see Cursor and fonts).
- **No auto-swatches.** Only on-demand swatches (`hexswatch`); issue #25 keeps auto-swatches on Windows for later.
- **Palette keys with no slot** in Windows Terminal's 20 scheme keys, which the build lists: Bold, Link, Cursor Text, Selected Text, Badge and Cursor Guide colors. Bold text in the default color loses the selected row's near-white `#DDE6DF`, the text under the green cursor and on a selection loses its set color, and links lose their blue; Windows Terminal draws its own instead. The prompt is unaffected: it uses ANSI names only.
