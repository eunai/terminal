# SAKURA design

## Source

A subject, not a screen or a scene: cherry blossom at night. SAKURA is the first theme with no picture behind it, so the repo holds no reference images; this section describes the subject in words.

What the subject gives the theme:

| Element | Look | Theme role |
|---|---|---|
| Night sky behind the branches | plum near-black | background |
| Blossom | saturated pink | foreground, ANSI 7, prompt label names, the prompt mark after a success |
| Center of the blossom | deep blossom pink | cursor, the SAKURA tag |
| Petal edges in light | near-white pink | bold, ANSI 15, prompt values, selected text |
| New leaves | spring green | ANSI green |
| Dusk shadow between the flowers | violet | ANSI magenta |
| Bark and shade | dark plum | dim text, selection, tab color, badge, cursor guide |

The theme takes its lightness and structure from NODE and PHOSPHOR, with more weight on NODE: a background at NODE's lightness, text as saturated as PHOSPHOR's amber, a blinking block cursor as NODE's (pink, not NODE's green), and a prompt of labels with one panel. The mood is quiet: pink text, muted other hues, and one loud color, red.

## Palette

Values live in [`palette.json`](palette.json); ratios come from `python3 tools/contrast.py sakura`. This section holds the reasons. Terms (SAKURA palette, Single palette, Surface color, Dim text, Label, Panel, Failure line) are defined in [`GLOSSARY.md`](../../GLOSSARY.md).

- **One palette for both macOS modes**, as NODE: `palette.json` holds a single `palette`, written to the ` (Light)`, ` (Dark)` and unsuffixed keys.
- **Background `#1A1418`**: a plum near-black at NODE's lightness (the same HLS lightness and saturation as NODE's `#141A16`, with the hue turned from green to plum), so the window is dark and the pink text looks related to it.
- **Foreground `#FFB7C5`** (11.1:1): saturated blossom pink, as saturated as PHOSPHOR's amber is, so the theme reads as cherry blossom at first sight.
- **Bold `#F7DDE4`** (14.2:1): a near-white pink, the petal edge in light. Share Tech Mono has one weight, so bold shows as this color.
- **ANSI red `#F5452E` and bright red `#FF6A4D`** (5.0 and 6.4): an orange-red, so errors do not look like pink text. Red is the one loud accent: measured as OKLCH chroma (colorfulness), red (0.22) and bright red (0.19) are the only ANSI colors above the text (0.085). The rule covers ANSI colors only: the cursor is not an ANSI color, and its deeper pink (0.14) is above the text on purpose.
- **Cursor `#FF8FA8`**, cursor text `#1A1418` (8.4:1): a deeper blossom pink than the text, the center of a blossom, so the cursor belongs to the subject and does not look like NODE's green cursor. Its depth and the blink keep it apart from the text. A blinking block, as NODE's.
- **ANSI green `#89A46F` and bright green `#A1BD87`** (6.6 and 8.8): a spring green at OKLCH hue 130, moved away from NODE's green (hue 154) and kept apart from SAKURA's yellow (hue 94). Contrast and chroma (0.08, below the text's) stay where the earlier leaf green had them.
- **ANSI magenta `#A892C4` and bright magenta `#C9B0E0`**: violet, not pink, so programs that print magenta do not look the same as normal text.
- **Yellow, blue and cyan** are NODE's hues moved 10% toward the text's pink, then set in lightness: they belong to one mood and still read as their hue.
- **Normals at 6.5:1, brights at 8.7–9.3:1**, as NODE's 6–7 and 8–9, so normal and bright stay apart.
- **ANSI 7 `#FFB7C5` and 15 `#F7DDE4`** equal foreground and bold. On a dark background they are text colors, graded at 4.5; the prompt draws labels in them.
- **Bright black `#815A67`** (3.1:1): dim text, a dark plum-pink, secondary but readable.
- **ANSI 0 `#0F0B0E`**: darker than the background, no target. Claude Code's sent-message band uses it; every Claude Code theme color reads on it.
- **Selection `#402B36`** with selected text `#F7DDE4` (10.2:1): a quiet dark plum surface, as in NODE.
- **Cursor guide `#261E23`**, **badge `#463A41`**, **tab color `#332B30`**: dark plum surfaces, as NODE's gray-green ones.
- **Link `#90A4B6`**: a muted blue, so links stand apart from pink text.

Contrast targets are shared by every theme and live in [SPRITE's design doc](../sprite/design.md#contrast-targets).

## Cursor and fonts

- Cursor: a blinking block (`Blinking Cursor` true; the block shape comes from the parent profile), deep blossom pink `#FF8FA8` with the background color under it.
- Fonts as every theme: Share Tech Mono 14 for text, JetBrains Mono Nerd Font Mono 10 for icons and other non-ASCII (SPRITE's design doc says why 14).
- Status bar: git and a fixed spacer, the layout every theme shares (NODE's). Its text colors are not palette colors: iTerm2's auto-rainbow, set to Automatic in the layout, writes its own colors into it.
- Window and keys as every theme: no transparency, no blur, the left Option key sends `Esc+`. Transparency and blur come from the parent profile: the profile leaves out every setting equal to the parent profile's value.
- Every other setting (keyboard map, ligatures, inherited parent profile) started from NODE's profile; Settings edits made later are kept, so the two may differ.

## Prompt

Two lines of labels on the terminal background, with one panel for the theme tag:

```
 SAKURA   DIR : …/lockpaw  BRANCH : main ⇡  TOOK 14s                  18:13
The petals fall. [1]
▮
```

- `SAKURA` is the only panel: `#1A1418` on `#FF8FA8`, dark on deep blossom pink, the cursor's color. Its fixed hex is the one exception to ANSI names; `contrast.py` grades it.
- Labels as NODE: name and colon in `white` (ANSI 7, blossom pink), value in `bright-white` (ANSI 15, near-white pink). Git state is `green`. `TOOK` appears for commands over 2 s; the clock sits on the right in `white`.
- The failure line appears only after a failed command, in `red`, with the exit code. "The petals fall." is the repo's own words, not a quote: the subject has no source to quote.
- `▮` is `white` (ANSI 7, the text's blossom pink, as PHOSPHOR's) on success and `red` on failure. It uses the ANSI name, so the prompt adds no fixed hex.
- `bash/bashrc` loads this config (`themes/sakura/starship.toml`) when `ITERM_PROFILE` is `SAKURA` (iTerm2), once per shell.
