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

## 2026-10-31: Windows platform: Windows Terminal and Git Bash

- The themes gain a second platform, native Windows, with all three themes. WSL is not a main target. Research: [`docs/research/20261031_1649-windows-terminal-and-shell/README.md`](research/20261031_1649-windows-terminal-and-shell/README.md).
- The terminal app is Windows Terminal and the shell is Bash in Git Bash. Windows Terminal has every must-have except auto-swatches: a light/dark color-scheme pair per profile, two-font fallback, reload of `settings.json` and a Settings UI to pull from; it is stable and already on the target PC. Git Bash keeps `bash/bashrc`, `hexswatch` and the Bash tests, and is the shell Claude Code's Bash tool uses on Windows. Rejected: WezTerm (nightly builds only since 2024, one theme per window, no Settings UI), Tabby (no reload after the repo writes its config; auto-swatches only through a plugin to write), Alacritty (no light/dark swap, no font fallback), PowerShell 7 and Nushell (every shell file and test rewritten).
- No Windows terminal app can add auto-swatches by itself, so Windows has on-demand swatches (`hexswatch`) only. A GitHub issue keeps auto-swatches for later (a ConPTY proxy or a terminal feature). Rejected: building a ConPTY proxy now.
- Each theme keeps one `palette.json` and one `starship.toml` for both platforms. Layout: `themes/<theme>/` holds what the platforms share; `iterm2/` and `windows-terminal/` each hold their terminal app's tools and per-theme files; `bash/`, `auto-swatches/`, `claude-code/`, `tools/`, `tests/` and `docs/` stay shared. Rejected: terminal-app subfolders inside each theme, and separate `macos/` and `windows/` trees.
- `./sync.sh` stays at the root and picks the terminal app by platform. On Windows, `settings.json` must stay a real file (a link breaks reload of Settings edits), so push and pull change only each theme's profile, found by GUID, and its two color schemes; other profiles and global settings stay. Rejected: fragments, whose reload and Settings-edit behavior is not documented.
- One `install.sh`, run in Git Bash on Windows: native links (Developer Mode is on), Starship from winget, Share Tech Mono as a user font, PHOSPHOR as the default profile, and Windows Terminal's global `theme` set to `system` once so the scheme pair follows Windows light/dark mode. Rejected: a separate `install.ps1`.
- Windows Terminal uses one font size for the text font and the icon font; start at 18 and check icons and SPRITE's panel edges on the PC.
- Every theme's cursor blinks, on macOS and Windows. Windows Terminal has no per-profile blink setting, and the person wants one behavior everywhere. This reverses SPRITE's and NODE's steady cursor.
- One Claude Code theme for every window and platform, kept in the repo and linked into `~/.claude/themes/`. It uses `ansi:` colors, so each window shows its own theme's palette. Rejected: three fixed-hex Claude Code themes switched by hand with `/theme`.
- Tests: `tests/run.sh` on the Mac checks the Windows files the build writes, and a GitHub Actions Windows runner runs the Windows tests on each PR. Visual checks run on the person's Windows PC.
- The glossary gains Platform, Terminal app, Shell and Claude Code theme; Default profile, Live profile and Settings edit now cover both terminal apps.

## 2026-10-31: iTerm2 folder (prefactor for the Windows platform)

- Each theme's iTerm2 profile and `.itermcolors` presets move to `iterm2/<theme>/`; `tools/build-iterm.py` becomes `iterm2/build.py`; the per-theme iTerm2 sync moves to `iterm2/sync.sh`. A theme is now a `themes/<theme>/` folder with a `palette.json` (before, one with a `profile.json`). The live profiles and every command's output stay as they were, apart from the new paths in messages.
- Root `./sync.sh` keeps the verbs, defaults, usage, theme list, the shared symlink and git hooks lines, and sources the chosen terminal app's `<app>/sync.sh`, which defines `app_links`, `app_status`, `app_pull` and `app_push` acting on `THEME`. Rejected: running the app's script as its own command, which would split the status output's symlinks section or repeat the shared helpers in each app.
- The platform picks the terminal app (macOS: `iterm2`; Git Bash: `windows-terminal`), and `TERMINAL_APP=<folder>` overrides it, so tests can drive either app on one machine.
- The Theme module gains `Theme.live(app)`, the live location per terminal app, computed at each call from `HOME` (read before Python's own home lookup, which ignores `HOME` on Windows) and `LOCALAPPDATA`. `iterm2/sync.sh` asks for it through `iterm2/build.py live THEME` instead of building the path itself.

## 2026-10-31: PHOSPHOR status bar pulled; the trigger key stays

- PHOSPHOR's Settings edits were pulled: the status bar is on (`Show Status Bar`, `Status Bar Layout`), and iTerm2 dropped the unsuffixed `Selected Text Color`. The same Settings edit had also removed `Enable Triggers in Interactive Apps`. That key lives once in `auto-swatches/triggers.json` for every theme, so the person chose to keep it there; the build wrote it back into PHOSPHOR's profile and a push restored it live. Auto-swatches stay on in Claude Code for every theme. Rejected: pulling the key's removal, which would have removed it from SPRITE and NODE on their next push. This is an exception to "Pulled settings are not hand-edited back in" (2026-10-31, "Settings edits win") for keys the repo owns once for all themes.

## 2026-10-31: Claude Code theme colors

- The Claude Code theme is `claude-code/terminal.json`, linked as `~/.claude/themes/terminal.json` (slug `terminal`, shown as "Screen terminal (ANSI)" in `/theme`). Base `dark-daltonized`; overrides use only `ansi:` colors.
- Text is `ansi:yellow`, not `ansi:white` as the spec suggested: ANSI 7 is 1.3:1 on SPRITE's backgrounds, and SPRITE's foreground, ANSI 0, is 1.1:1 on PHOSPHOR and NODE. No ANSI color is every theme's foreground; yellow reaches 7.0 on PHOSPHOR, 7.1 on NODE and 4.6 and 5.5 on SPRITE's Dimmed and Light palettes. Accents use ANSI 1-6 and 9-14 (at least 4.5 everywhere); dim text and borders use `blackBright` (3.0).
- SPRITE's earlier pairing with a light built-in Claude Code theme is replaced by the shared theme. Tokens that paint a surface stay unset, so `dark-daltonized`'s dark diff and message backgrounds still show on SPRITE.

## 2026-10-31: Windows Terminal build and push

- Each theme's Windows Terminal profile and color schemes live together in `windows-terminal/<theme>/profile.json`, shaped like a fragment (`{"profiles": [profile], "schemes": [...]}`), so one file compares with what the theme owns in `settings.json`. The profile's non-color keys are edited there; `windows-terminal/build.py` writes its `colorScheme` pair, its `tabColor` and the schemes from `palette.json`. Rejected: separate profile and scheme files.
- A palette pair gives two color schemes, `SPRITE Light` and `SPRITE Dimmed`; a single palette gives one scheme, `NODE` or `PHOSPHOR`, named for both modes in the profile's `{light, dark}` pair. Rejected: two identical schemes for a single palette, which a Settings edit to one of them would split.
- Palette keys with no slot in Windows Terminal's 20 scheme keys (badge, bold, cursor guide, cursor text, link, selected text) are named by the build. The profile has one `tabColor`, so SPRITE takes its Dimmed palette's tab color (as the unsuffixed iTerm2 keys mirror dark) and the build names the Light palette's tab color as having no slot.
- Profile GUIDs are new (lower case in braces, as Windows Terminal writes them) and recorded in `install.sh` as `<THEME>_WT_GUID`, beside the iTerm2 GUIDs. Starting values: Git Bash by full path as a login shell (`--login -i`), starting folder `%USERPROFILE%`, `Share Tech Mono, JetBrainsMono Nerd Font Mono` at 18, a filled box cursor (the iTerm2 profiles' block), opacity 99 with acrylic (iTerm2's 1% transparency with blur).
- A push replaces the profile with the same GUID and the schemes with the same names in `settings.json`, keeps every other key, and writes the whole file at once. `settings.json` may hold comments and trailing commas; the push writes plain JSON back, so its comments are lost (Windows Terminal's own Settings saves drop them too). A missing `settings.json` is created with just the theme. A file that does not parse even as JSON with comments stops the push and is left as it was.
- Status reports `ok`, `MISSING` or `DIFFERS` for the live profile and schemes, and whether `palette.json` has unpushed edits. Pull, and the last-sync snapshot that tells an unpushed repo edit from a Settings edit, come next (#18); until then pull refuses and a push replaces Settings edits to the theme's own profile and schemes.

## 2026-10-31: Prompt from the Windows Terminal profile

- In Windows Terminal, `bash/bashrc` picks the theme's Starship config from `WT_PROFILE_ID`, the profile GUID Windows Terminal sets. It reads the GUIDs from the `<THEME>_WT_GUID` lines in `install.sh` at shell start, so they stay recorded in one place; a test changes a GUID there and checks the prompt follows. The match ignores case and braces. `ITERM_PROFILE` is checked first and behaves as before; an unknown or missing GUID gives PHOSPHOR's prompt. Rejected: a copy of the GUIDs in `bash/bashrc`, which could drift from `install.sh`; reading them from `windows-terminal/<theme>/profile.json`, which needs a JSON parser at every shell start.

## 2026-10-31: CI on macOS and Windows

- `.github/workflows/test.yml` runs `tests/run.sh` on `macos-latest` (Bash 5 and Starship from Homebrew) and `windows-latest` in Git Bash (Python from `actions/setup-python`, Starship from Chocolatey, `MSYS=winsymlinks:nativestrict` so `ln -s` makes native links or fails), for PRs to `master`, pushes to `feat/windows-platform` and pushes to `ci/**` branches. Rejected: running on every push, which spends macOS minutes on every branch.
- `.gitattributes` sets `* text=auto eol=lf`: Git for Windows installs with `core.autocrlf=true`, which would check scripts and JSON out with CRLF. A test clones with `core.autocrlf=true` and looks for CR.
- `tools/python.sh`, sourced by `./sync.sh` and `tests/lib.sh`, keeps `python3` when it runs Python 3 and otherwise uses `python` or `py -3` (the `python3` Windows finds may be the Microsoft Store stub). On Windows it also drops the CR Python writes to stdout, so `$(python3 ...)` reads as on macOS. It is the repo's one Python finder: `windows-terminal/sync.sh` calls `python3` through it instead of keeping its own (`WT_PY`). The Theme module and `windows-terminal/build.py` write JSON with `newline="\n"`. Rejected: changing every Python tool's stdout, which each new tool would have to repeat.
- The sandbox sets `TERMINAL_APP=iterm2` (Windows' default is `windows-terminal`) and `LOCALAPPDATA` under the temporary `HOME`. Tests that one platform cannot run call `skip` with a reason: file names with a newline (Windows), the platform default being iTerm2 (macOS only), and the fallback prompt from `~/.config/starship.toml`, which Starship on Windows looks for in the user profile, not in `HOME`.

## 2026-10-31: Windows branch of install.sh

- One `install.sh` picks its branch from the platform (macOS: iTerm2; Git Bash: Windows Terminal), and `TERMINAL_APP=iterm2|windows-terminal` overrides it as it does for `./sync.sh`, so the tests run the Windows branch on a Mac against stand-ins for `winget` and `reg`. Both branches make the four links (`~/.bash_profile`, `~/.bashrc`, `~/.config/starship.toml`, the Claude Code theme) and set the hooks path. macOS only: Homebrew, the AutoLaunch link, iTerm2 shell integration, login shell, launchd PATH, `defaults`.
- On Windows, install first makes a test link with `MSYS=winsymlinks:nativestrict` and stops, before linking anything, when it gets no native link (Developer Mode off). It never leaves copies in place of links.
- Share Tech Mono is kept in the repo (`windows-terminal/fonts/`, with its SIL Open Font License) and installed for the user: copied to `%LOCALAPPDATA%\Microsoft\Windows\Fonts` and registered under `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts`, so it needs no administrator rights and no download. `windows-terminal/load-font.ps1` then loads it into the session and broadcasts the font change, as Windows' own font install does, so it works before the next sign-in. Rejected: downloading it from Google Fonts at install time (network access, and a checksum to keep). JetBrains Mono Nerd Font Mono is checked, not installed; install names the `winget` command when it is missing. Starship comes from `winget install --id Starship.Starship`.
- After pushing every theme, install sets Windows Terminal's `defaultProfile` to PHOSPHOR's GUID and the global `theme` to `system` with `windows-terminal/build.py global KEY VALUE`, which reports `ok` when the key already holds the value. It does this once per clone: a marker in the git folder (`windows-terminal-globals-set`) makes a re-run leave them, so a later Settings edit to them wins, and `./sync.sh` never touches global settings. Delete the marker to have install set them again. Rejected: setting them on every run, as the macOS `defaults write` lines do, which would undo the person's choice.

## 2026-10-31: Windows Terminal pull and the last-sync snapshot

- `./sync.sh pull <theme>` with Windows Terminal reads the theme's profile (by GUID) and color schemes (by name) from `settings.json` into `windows-terminal/<theme>/profile.json`, then writes the schemes' 20 colors and the profile's `tabColor` back into `palette.json` as `#RRGGBB` in upper case (`#rgb` expanded; anything else stops the pull) (SPRITE: `SPRITE Light` into `light`, `SPRITE Dimmed` into `dark`). If the person chose another scheme for the profile in Settings, its colors become the theme's; a built-in scheme, whose colors are in Windows Terminal's `defaults.json` rather than `settings.json`, stops the pull with a hint to duplicate it in Settings; the profile's own `foreground`, `background`, `cursorColor` and `selectionBackground` overrides move into every palette of the theme and leave the profile. A single palette whose profile names different light and dark schemes takes the dark one. Palette keys with no slot in a scheme keep their values; the Theme module writes `palette.json`. A part missing from `settings.json` (a scheme renamed or deleted in Settings) counts as a Settings edit: status says pull, push refuses, and pull keeps the profile's other edits and restores the missing part from the repo. It then rebuilds and pushes, as the iTerm2 pull does, so status reads `ok` after and the profile's `colorScheme` pair stays the repo's.
- The last-sync snapshot is the theme's part of `settings.json` after each push or pull, kept untracked in the git folder as `<theme>-windows-terminal-last-sync.json` (found with `git rev-parse --absolute-git-dir`, so it works in a worktree). Before the first sync the committed repo file stands in, as for iTerm2. Status says `DIFFERS ... -> ./sync.sh push <theme>` for an unpushed repo edit and `DIFFERS ... -> ./sync.sh pull <theme>` for a Settings edit. Push refuses over a Settings edit, and pull refuses over unpushed `palette.json` edits, with the iTerm2 messages. This replaces the interim behavior in the previous entry.
- A `settings.json` that does not parse shows as `BROKEN` in status and stops push and pull without changing anything; it is never taken for a Settings edit. Known limit: push and pull write `settings.json` back without its comments.

## 2026-10-31: Sent-message band in the Claude Code theme

- `userMessageBackground` is `ansi:black`, so the band behind a sent message is each window's ANSI black: `#0A0D0B` on NODE and `#000000` on PHOSPHOR, a near-invisible darker band with text (`ansi:yellow`) at 7.9 and 7.6. Before, it was unset and took dark-daltonized's fixed gray, which looked off-palette on NODE. Cost: SPRITE's ANSI black is dark on a light background, so SPRITE's sent messages read at 1.6 to 1.9. This reverses leaving every surface token unset, for this token only. Rejected: a fixed hex for NODE (clashes with PHOSPHOR and SPRITE), `ansi:white` (works on SPRITE only), and keeping the base gray. No ANSI index is a quiet surface in every theme. Rejected too: a value that follows each window's own background or paints no band. Claude Code's theme docs (code.claude.com/docs/en/terminal-config, "Create a custom theme") list only `#rrggbb`, `#rgb`, `rgb(r,g,b)`, `ansi256(n)` and `ansi:<name>` for the 16 standard ANSI colors, and say "invalid color values are ignored", so `default`, `transparent` or `none` would fall back to the base gray.

## 2026-11-01: Windows PC check results

- Results of the checks on the person's Windows PC that the "Windows platform: Windows Terminal and Git Bash" entry (2026-10-31) left for it. They record what was reported on GitHub; results were not itemized per check.
- Install: the person ran `install.sh` in Git Bash, and the Windows agent confirmed the result (issue #20 comment 6552494642): the four links are native symlinks into the repo, Starship is on PATH, Windows Terminal's `defaultProfile` is PHOSPHOR's GUID and its global `theme` is `system`, and `./sync.sh status` prints only `ok` lines. The Homebrew guard was verified on the PC: `bash -lic exit` prints no `brew` line, and `ONLY=homebrew tests/prompt.test.sh` passes (#20 comment 6552646467).
- PC suite: #27 (three tests that failed in Git Bash on the PC but passed on the CI Windows runner) was fixed by dcadff1 (sandbox repos track links where Git sets `core.symlinks=false`) and c001a0c (Starship prompts render without the shell's `STARSHIP_SHELL`). `tests/run.sh` passed in Git Bash on those two commits before they were rebased onto docs-only commits; after the rebase only the three tests were re-run, and they pass (#27 comment 6552835083).
- Visual checks: the Windows agent gave the person the checklist (Share Tech Mono and icons at size 18, SPRITE's panel edges, PHOSPHOR's bold text, live switching between Windows light and dark mode, `hexswatch`, and the Claude Code theme with its sent-message band in PHOSPHOR, NODE and SPRITE windows). The person answered "it's all working as intended" (#27 comment 6552835083), then, after testing all three themes, "All looks good. NODE is slightly hard to see, but it's OKAY with me." (#27 comment 6552866486). The font size stays 18.
- NODE stays unchanged: the person accepted that it is slightly hard to see on the PC.

## 2026-11-08: Themes may come from game scenes; SURAMAR

- A theme may now come from a game scene (a place in a game world), not only from a screen (a game screen or a real-world display). The first is SURAMAR, the city of Suramar at dusk in *World of Warcraft: Legion*. Rejected: anchoring SURAMAR on a Suramar game screen (the zone map, a UI panel), which would have kept the old rule only in name.
- SURAMAR is a dark theme with a mid-dark background (about L\*30, a lifted violet night sky) rather than a near-black one, with one palette. It stays below `tools/contrast.py`'s dark cutoff (luminance 0.18), so ANSI white and bright white are graded as text. Its ANSI black is a night-sky indigo darker than the background, so Claude Code's `ansi:black` sent-message band shows as a darker strip.
- SURAMAR's prompt character is the Nerd Font crescent (`nf-md-moon_waning_crescent`, U+F0F65), green on success and red on failure, not the `☾` (U+263E) first chosen: `☾` is in neither shared font (Share Tech Mono, JetBrains Mono Nerd Font Mono), so iTerm2 would draw it from a proportional fallback font. The Nerd Font crescent is in the Mono font and takes one cell. The person chose it when the implementer reported the gap.
- SURAMAR is verified on iTerm2 first. Its Windows Terminal profile is built on the Mac so the repo stays consistent with `palette.json`, and the Windows agent pushes and checks it on the PC through a GitHub issue. PHOSPHOR stays the Default profile.
