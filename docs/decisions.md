# Decisions

Newest last. Append a dated entry for each design decision: what was chosen, what was rejected, why.

## 2026-10-29: Bash 5 everywhere

- Login shell is Homebrew Bash 5 (`chsh`), so Claude Code, Codex, and iTerm2 all run it. Rejected: agent-only overrides, because Codex has no shell setting and always uses the login shell.
- launchd user PATH puts Homebrew first so GUI-launched apps find Bash 5.
- zsh setup (oh-my-zsh, powerlevel10k) left in place as a fallback. Its git aliases were not ported; shell history showed none in use.

## 2026-10-29: SPRITE theme

- Prompt: Starship (works in bash; p10k is zsh-only). Rectangular blocks, two lines, git, duration, clock, language versions, and the Otacon failure line.
- Font: Share Tech Mono for text, JetBrains Mono NF for icons. Rejected: Monaspace Krypton (less on-theme), keeping JetBrains Mono (no theme feel).
- Profile shipped as an iTerm2 Dynamic Profile so the original profile stays untouched.
- Chrome: Minimal theme, sage tabs, roomier margins. Rejected: a background image of the sidebar frame (stretches badly).

## 2026-10-29: Contrast and modes

- Contrast held to WCAG AA for text and ANSI colors; dim text and cursor at 3:1.
- One profile with separate light and dark colors following macOS appearance. Rejected: two profiles switched by hand.
- Light mode uses the pale outer frame `#C9CFC2`.
- Dark background softened from `#3D413D` to `#464B46` at the person's request (too contrasty), with ANSI colors, dim text and cursor lifted to keep their targets.
- Starship items on the terminal background use ANSI names instead of a per-prompt appearance hook.

## 2026-10-29: This folder

- `~/.terminal` (first named `~/.bash`, renamed because it covers iTerm2 and Starship, not just bash) is the source of truth with symlinks out; the iTerm2 profile is synced, not symlinked, because iTerm2 rewrites it.
- Colors round-trip: `palette.json` (hex, agent-edited) and `sprite.json` (iTerm2-edited) sync both ways; `sync.sh` refuses to overwrite unsynced edits on either side.
- Local git repository, no remote.

## 2026-10-29: Dark mode becomes dimmed light

- Dark mode is now the light theme at 90% brightness (background `#B5BAAF`, RGB × 0.90), because the person preferred the light look. Replaces the charcoal `#464B46` dark palette (in git history).
- ANSI colors darkened to keep the light-mode targets (normal 5.5, bright 4.5, dim 3). Rejected: reusing light's colors as-is (below AA), darkening only to 4.5 (normal and bright blur together).
- Surfaces (selection, tab, cursor guide, ANSI 7/15) scaled × 0.90 too. Rejected: keeping light's surfaces (selection stands out less).

## 2026-10-29: Dimmed palette at 80%, Automatic chrome

- Dimmed palette lowered to 80% brightness (`#A1A69B`). Rejected: 85% and 75%.
- ANSI colors held at 4.5:1 for both normal and bright, with brights more saturated. Rejected: keeping light's 5.5 target for normals (they turned near-black and hard to tell from text), and reusing light's colors (below AA).
- Selection kept at 85% so selected text stays above 4.5.
- Window theme changed from Minimal to Automatic so the toolbelt and tab bar are dark in Dark mode. iTerm2 offers no toolbelt color setting, and Minimal copies the terminal background into all chrome. Cost: Minimal's merged title bar. Dimmed tab color set to the old charcoal `#464B46`.
- Glossary started in `CONTEXT.md`.

## 2026-10-29: Repo scope and hex swatches

- The repo holds instructions and tooling for editing the terminal experience in iTerm2; `AGENTS.md` leads with that.
- Hex colors are previewed by `hexswatch`, a bash pipe filter that paints each `#RRGGBB` in its own color (24-bit SGR). Rejected: a Change Style trigger plus Python RPC (only tints the first code per line, untested) and Highlight Text triggers (fixed colors only). See `docs/research/20261029_1855-iterm2-hex-color-preview/`.
- Commit messages carry no AI attribution or trailers.

## 2026-10-29: Dimmed palette at 85%

- Dimmed palette raised from 80% to 85% brightness (`#ABB0A5`) at the person's request.
- ANSI keeps the 4.5:1 rule with more saturated brights. Rejected: returning to light's 5.5 / 4.5 targets, which 85% would allow but makes normals darker.
- Selection now scales by the same 0.85 as the background.

## 2026-10-29: Auto-swatches and one glossary

- Auto-swatches: a Change Style trigger in the profile calls `hex_sgr` from `iterm2/scripts/hex_sgr.py` (AutoLaunch, iTerm2's Python runtime: `uv`-managed Python 3.12.13 in 3.7.6, not the 3.14.0 the old runtime manifest listed) and swatches the first hex code per line. Accepted that limit; `hexswatch` stays for full coverage.
- Runtime: iTerm2's own, linked from the repo into `Scripts/AutoLaunch/`. Rejected: Homebrew Python 3.15 under launchd (needs iTerm2 to accept outside API connections; the script uses nothing from 3.15).
- Off in full-screen apps (`Enable Triggers in Interactive Apps` false): vim and less redraw over swatches and multiply calls. Claude Code draws inline, so it is covered; Codex (alternate screen) is out of scope for now.
- Committed with the trigger on once it works on this Mac, so `sync.sh status` stays meaningful; new Macs install the runtime first or turn it off.
- `CONTEXT.md` merged into `GLOSSARY.md` (one glossary; the person's naming choice).
- `sync.sh` remembers the live profile as of the last push or pull (`.git/sprite-last-sync.json`, untracked). A repo edit to `sprite.json` now reads as "unpushed edits -> push" and pushes; only an iTerm2-side change blocks push. Before, any direct `sprite.json` edit blocked push.

## 2026-10-29: Auto-swatches cover every hex code (up to 8)

- Replaced the single first-match trigger with eight Change Style triggers, one per position counted from the end of the line, because Change Style fires only once per line per trigger. Lines with more than eight hex codes get swatches on the last eight. Rejected: counting from the start (seconds per line on `##`-heavy Markdown), a ninth first-match trigger (extra call on most lines).
- Turning auto-swatches on or off is now done in `sprite.json` plus `./sync.sh push` rather than toggling eight triggers in Settings.

## 2026-10-29: Auto-swatches run in full-screen apps

- Turned `Enable Triggers in Interactive Apps` on. Claude Code 2.1.314 draws on the alternate screen, so with the setting off the triggers never ran there; that reverses the "Claude Code draws inline" assumption above. Cost: triggers now also run in vim, less and Codex, where a redraw can wipe a swatch. `hexswatch` stays the reliable route.

## 2026-10-30: One folder per theme

- The repo becomes "MGS2 terminal themes": each theme lives in `themes/<theme>/` (lower-case name) with its iTerm2 profile (`profile.json`), palette, generated presets, Starship config, design doc and reference images. Shared material (shell startup, auto-swatches, tools, decisions, research, references, agent docs, glossary) stays outside. Rejected: NODE's files beside SPRITE's in `iterm2/` and `starship/` with a theme argument (a theme's files scattered over four folders), and copied tools per theme (fixes would drift).
- The theme name is the tool interface: `sync.sh <status|pull|push> [theme]`, `build-iterm.py <cmd> THEME`, `contrast.py [theme]`. Themes are found from the folders. With no theme, `push`, `pull` and `contrast.py` act on `sprite`, so old habits keep working, and `status` reports every theme.
- Each theme's live Dynamic Profile is `<theme>.json`, so SPRITE's `sprite.json` keeps its name and iTerm2 sees no change. Last-sync records stay untracked, `.git/<theme>-last-sync.json`.
- The eight Auto-swatches triggers and their two companion keys live once, in `auto-swatches/triggers.json` beside `hex_sgr.py`; the build writes them into every theme's profile and `pull` writes Settings edits back. Turning auto-swatches on or off is one edit plus a push of each theme.
- The move left SPRITE's generated profile and presets byte-identical; `tests/sync.test.sh` checks that against the pre-move commit.
- First test suite, `tests/run.sh`: Bash 5, Python 3 standard library and `starship` only, on a temporary copy of the repo with a temporary `HOME`.
- `install.sh` replaces its own stale links into this folder instead of backing them up as `*.pre-terminal`.
- On a dark background `contrast.py` grades ANSI 7 and 15 as text (4.5), since there they are light text colors, not surfaces.

## 2026-10-30: NODE theme

- NODE, from the MGS2 Name Entry screen, is a second iTerm2 profile beside SPRITE with its own fixed GUID (`986EFFD6-46A2-4E2A-A4B8-7548F4127980`, recorded in `install.sh`) and live file `node.json`. SPRITE stays the default; the person picks NODE per window. Rejected: replacing SPRITE's Dimmed palette with NODE's colors (the Dimmed palette is a deliberate light look, and NODE is a different screen).
- One NODE palette for both macOS modes, written to the ` (Light)`, ` (Dark)` and unsuffixed keys. Rejected: a light NODE variant (out of scope).
- The screen's red is used only as ANSI red and bright red, the one saturated color; every other hue is muted toward gray-green, so failures are what glows.
- The prompt uses labels (`DIR : …`) on the terminal background in ANSI names, not panels, because the screen draws its form as labels on one surface. Language-version modules left out.
- The prompt is chosen in `bash/bashrc` from `ITERM_PROFILE` (`NODE` → NODE's config through `STARSHIP_CONFIG`; anything else → SPRITE's `~/.config/starship.toml`), once per shell. Rejected: switching mid-session when the profile changes.
- Failure line quotes the Colonel: `Not 'Nerd' -- Node. [<status>]`.
- Hex values sampled from the Name Entry screenshot (labels, selected row, input green) and the wallpaper (glowing red, brighter than Name Entry's), then tuned with `contrast.py node`; reasons in `themes/node/design.md`.

## 2026-10-30: Hooks for mechanical rules, CODING_STANDARDS.md for judgement calls

- After the NODE retro: `githooks/commit-msg` rejects AI attribution and non-Conventional subjects, and `githooks/pre-commit` rejects bash shebangs other than `#!/usr/bin/env bash`. `install.sh` sets `core.hooksPath`; `sync.sh status` reports it. Both rules left `AGENTS.md` except the line that overrides harness attribution instructions, which now also covers PR bodies (the person's choice).
- Rejected: a script that flags glossary _Avoid_ terms in docs. A prototype found 37 hits, nearly all valid uses ("Dimmed palette" as SPRITE's term, "Nerd Font"), because each _Avoid_ list is scoped to one entry's meaning. It went to `CODING_STANDARDS.md` as a judgement call.
- Not done for now: running `tests/run.sh` in a pre-commit hook or CI (the person's choice).

## 2026-10-31: One Theme module for the Python tools

- `tools/theme.py` (standard library only) now holds every theme fact the Python tools share: the default theme (`sprite`), theme lookup and its unknown-theme message, whether a theme has a palette pair or a single palette (only this module reads the `palette.json` shape), hex to iTerm2 conversion, preset names, the live profile path, and the build, extract and extract-triggers steps. `build-iterm.py` and `contrast.py` keep their commands, arguments and output; `same` stays in `build-iterm.py`. Before, the palette-shape check sat in four places and the lookup, conversion and live path were copied between tools.
- Reverses "Tools stand alone" in `CODING_STANDARDS.md`: each tool puts its own folder on `sys.path` before `import theme`, so `python3 -I` still works from any folder (Python 3.14 under `-I` does not search the script's folder).
- `contrast.py` now prints exactly the build tool's unknown-theme message, without its former `usage:` line.
- `sync.sh` is unchanged and keeps its own theme list, live path and default theme; moving its sync decisions to Python is a later, separate change (candidate 2 of the architecture review). SPRITE's build stays byte-identical to the pinned pre-move commit.
- Glossary gains Live profile, Preset, Palette pair and Single palette; code uses `paired` for a palette pair.

## 2026-10-31: Settings pull adds Esc+ and keeps iTerm2's default-dropping

- SPRITE's Option key sends Esc+ (`Option Key Sends` 2), set in iTerm2 Settings and pulled into the repo.
- iTerm2 leaves out keys equal to the parent profile's value when it saves a dynamic profile (here `Window Type` 0, and NODE's `Cursor Type` 2, both inherited from the parent profile "Default") and writes keys in its own order. The repo keeps that, except NODE's `Cursor Type` 2 (block), which is written back explicitly: NODE's design needs a block cursor, and an omitted key would follow whatever "Default" is set to on that Mac. A later pull may drop it again; the NODE cursor test then fails, and the fix is to re-add it.
- The SPRITE byte-for-byte test pin moves from the pre-move commit to this pull, the last deliberate SPRITE change.

## 2026-10-31: Themes may come from any screen; PHOSPHOR theme

- A theme is now a look taken from a game screen or a real-world display, no longer only from *Metal Gear Solid 2*. The repo is retitled "Screen terminal themes" (README, `AGENTS.md`, `GLOSSARY.md`, `install.sh`). Rejected: reaching amber through MGSV's iDroid to keep the MGS2-only rule, and an "outside themes" glossary section.
- PHOSPHOR, after 1980s amber CRTs and the amber Pip-Boy in *Fallout: New Vegas*, with equal weight, is a third profile with its own GUID (`66417556-39F6-45DE-AB0B-B4DB2A94DB55`, in `install.sh`) and live file `phosphor.json`. SPRITE stays the default.
- One PHOSPHOR palette for both macOS modes. Text is P3 CRT amber `#FFB000` on warm near-black `#120D06`. Rejected: the Pip-Boy's yellower `#FFB642`, a mix of the two, and pure black.
- ANSI hues are tinted 12% toward amber, not strict monochrome: red and green in diffs must stay apart. Red is the most saturated color. Rejected: strict mono and "mono plus red".
- Selection is inverse amber (dark text on an amber bar), like the Pip-Boy highlight.
- CRT effects: a blinking block cursor only. Rejected: a tiled scanline background image (iTerm2 has no CRT shader).
- Font stays Share Tech Mono. Rejected: VT323 and Monofonto (the Pip-Boy font, not on Homebrew).
- The prompt uses NODE's labels plus one panel, the `PHOSPHOR` tag in dark on amber. The failure line is the RobCo terminal warning `!!! WARNING: LOCKOUT IMMINENT !!! [<status>]`. `bash/bashrc` picks the config from `ITERM_PROFILE` (`NODE` or `PHOSPHOR`).
- Reference images: a New Vegas STATS screenshot (© Bethesda, from the Fallout Wiki) and an IBM 5155 amber CRT photo (Hubert Berberich, CC BY-SA 3.0, Wikimedia Commons, scaled down), credited in the README and `themes/phosphor/design.md`. No free photo of an early Bloomberg Terminal screen was found.

## 2026-10-31: Settings edits win; PHOSPHOR is the default profile

- The person changes profiles in iTerm2's Settings window (Settings edits) and keeps them, so the repo takes them in with `./sync.sh pull <theme>` instead of pushing the repo over the live profiles. SPRITE and PHOSPHOR were pulled as they were. SPRITE's only change was the order of its keyboard map entries. PHOSPHOR's Settings edits set ANSI 0 and selected text to `#000000` (were `#0A0703` and `#120D06`; selected text on selection is now 9.4:1), and iTerm2 dropped `Cursor Type`, equal to the parent profile "Default" (block), and reordered keys. Pulled settings are not hand-edited back in. Rejected: pushing the repo over the live profiles, which would have discarded the Settings edits.
- Tests check only a theme profile's identity (`Name`, `Guid`, `Dynamic Profile Parent GUID`) and what the repo controls (palette colors and contrast, the auto-swatches triggers and their companion keys, presets). Font, cursor type, blinking cursor, tab-color use and background image checks are gone from the NODE and PHOSPHOR identity tests. Rejected: keeping the cursor checks, which fail whenever iTerm2 drops a key equal to the parent profile's. This reverses the part of "Settings pull adds Esc+ and keeps iTerm2's default-dropping" that wrote NODE's `Cursor Type` 2 back explicitly: NODE's `profile.json` keeps it for now, and a later pull may drop it.
- The SPRITE byte-for-byte test and its pin are removed; `build_leaves_committed_files_unchanged` catches build regressions for every theme. Rejected: moving the pin to this pull, since every Settings edit to SPRITE would move it again.
- PHOSPHOR is the default profile: `install.sh` sets `Default Bookmark Guid` to `$PHOSPHOR_GUID` (the person had already chosen it in iTerm2). This reverses "SPRITE stays the default" in the 2026-10-30 "NODE theme" entry and in "Themes may come from any screen; PHOSPHOR theme". The glossary gains Default profile (the theme new windows open with), Parent profile (the iTerm2 profile named "Default" every theme inherits from) and Settings edit.
- `~/.config/starship.toml` links to `themes/phosphor/starship.toml`. `bash/bashrc` picks SPRITE's (`ITERM_PROFILE` `SPRITE Ver.2.21` or `SPRITE`), NODE's and PHOSPHOR's configs explicitly, and otherwise unsets `STARSHIP_CONFIG`, so a shell with no profile name gets PHOSPHOR's prompt. Rejected: keeping SPRITE's prompt as the fallback, which would no longer match the window a new shell opens in.
- Tools run with no theme name (`sync.sh push` and `pull`, `contrast.py`, `build-iterm.py`) still act on `sprite`; `theme.DEFAULT` and `sync.sh` are unchanged. Rejected: changing the tool default to match the default profile, which would change what existing commands do. The docs now say the tool default is not the default profile.
