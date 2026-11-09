# ~/.terminal: Screen terminal themes

Instructions and tooling for the terminal setup on two platforms, macOS (terminal app iTerm2) and Windows (terminal app Windows Terminal, shell Bash in Git Bash): **themes** taken from screens, in games and on real displays, and from game scenes (PHOSPHOR, the Default profile new windows open with, after 1980s amber CRTs and the *Fallout: New Vegas* Pip-Boy; from *Metal Gear Solid 2*: SPRITE, styled after Otacon's photo viewer "SPRITE Ver.2.21", and NODE, after the Name Entry screen; from *World of Warcraft: Legion*: SURAMAR, the city of Suramar at dusk, a dark theme on a mid-dark background) and the Bash 5 shell setup behind them. This folder is the **source of truth**: on both platforms `~/.bashrc`, `~/.bash_profile`, `~/.config/starship.toml` (PHOSPHOR's prompt) and `~/.claude/themes/terminal.json` (the Claude Code theme) are symlinks into it. The one exception is each theme's live profile, which the terminal app must own as a real file (iTerm2's `DynamicProfiles/<theme>.json`, the theme's part of Windows Terminal's `settings.json`); `./sync.sh` keeps it and the repo's copy in step.

Each theme is one folder, `themes/<theme>/` (theme names are lower case: `sprite`, `node`, `phosphor`, `suramar`), holding what every platform shares: `palette.json` (its colors as hex), `starship.toml`, `design.md` and reference images. iTerm2's part lives in `iterm2/`: each theme's `iterm2/<theme>/profile.json` (the iTerm2 profile) and generated `.itermcolors` presets, the build tool `iterm2/build.py` and the sync step `iterm2/sync.sh`. Every tool takes the theme name; with none, `push`, `pull`, `contrast.py` and `iterm2/build.py` act on `sprite` (the tool default, not the Default profile), and `./sync.sh status` reports every theme. Windows Terminal's part lives in `windows-terminal/`: each theme's `windows-terminal/<theme>/profile.json` (its Windows Terminal profile and color schemes; the build writes the colors from `palette.json`), the build tool `windows-terminal/build.py` and the sync step `windows-terminal/sync.sh`, which merges them into Windows Terminal's `settings.json` (push, pull and status). `./sync.sh` picks the terminal app by platform (macOS: iTerm2; Git Bash: Windows Terminal); `TERMINAL_APP=iterm2 ./sync.sh ...` or `TERMINAL_APP=windows-terminal ./sync.sh ...` picks it explicitly, as the tests do. Shared material stays outside `themes/`: `bash/`, `auto-swatches/`, `tools/` (`contrast.py`, and `theme.py`, the Theme module), `docs/`, `GLOSSARY.md`.

Every change ends the same way: `tests/run.sh` passes, `./sync.sh status` prints only `ok` lines, `python3 tools/contrast.py <theme>` prints only `ok` grades for every theme, and the change is committed. In Git Bash, run the Python tools with `py -3` where `python3` is missing.

## Change a color

`./sync.sh` acts on this platform's terminal app and rebuilds only its repo files. Whenever `palette.json` changes (an edit or a pull), also run the other app's build, `python3 iterm2/build.py build <theme>` or `python3 windows-terminal/build.py build <theme>`, so both apps' files match it before the commit; the other platform then takes the change with `./sync.sh push <theme>`.

1. Run `./sync.sh status`. If a theme's live line says `DIFFERS ... -> ./sync.sh pull <theme>`, run that to capture Settings edits. Settings edits win: pull them, never push the repo over them.
2. Edit the hex value in `themes/<theme>/palette.json`. Keys are iTerm2 color names. For SPRITE, edit under `light` first; then re-derive the same key under `dark` (the Dimmed palette) by the rule in `themes/sprite/design.md`. NODE, PHOSPHOR and SURAMAR have one palette, `palette`, shown in both modes. Keys with no Windows Terminal slot (the build lists them) show only in iTerm2.
3. Run `./sync.sh push <theme>`. The terminal app reloads the profile by itself.
4. Run `python3 tools/contrast.py <theme>`. Done when every graded line reads `ok`; adjust lightness (keep the hue) until it does.

## Change other profile settings (font, blur, cursor shape)

Each terminal app has its own profile per theme: edit the non-color keys in `iterm2/<theme>/profile.json` or in the profile inside `windows-terminal/<theme>/profile.json` (the build owns its `colorScheme`, `tabColor` and `schemes`), then `./sync.sh push <theme>` on that platform. A setting meant for both platforms is two edits; the Windows section of `themes/<theme>/design.md` lists what Windows Terminal cannot match. If the person changed a setting in the terminal app's Settings window instead (a Settings edit), run `./sync.sh pull <theme>` and keep what comes back: iTerm2 leaves out keys equal to the parent profile's value, and the repo does not write them back. Tests check only a profile's identity (Name, Guid, parent profile) and what the repo owns (palette, auto-swatches, presets, color schemes), not fonts, cursor or other settings.

## Change the prompt

Edit `themes/<theme>/starship.toml`; the next prompt picks it up. `bash/bashrc` loads SPRITE's, NODE's, PHOSPHOR's or SURAMAR's config when `ITERM_PROFILE` (iTerm2) is `SPRITE Ver.2.21` (or `SPRITE`), `NODE`, `PHOSPHOR` or `SURAMAR`, or when `WT_PROFILE_ID` (Windows Terminal) is that theme's `<THEME>_WT_GUID` in `install.sh`, and `~/.config/starship.toml` (PHOSPHOR's, the Default profile's) otherwise, once per shell. Give anything drawn directly on the terminal background an ANSI color name (`red`, `green`, `yellow`), so it follows the palette (and SPRITE's light/dark swap). SPRITE's panels with their own `bg:` keep fixed hex; NODE uses labels only, with no `bg:` and no hex; PHOSPHOR and SURAMAR use labels plus one panel, their tag. Done when `starship prompt` renders without warnings and `tools/contrast.py <theme>` grades the panels `ok`.

## Change the Claude Code theme

Edit `claude-code/terminal.json` (linked as `~/.claude/themes/terminal.json`); Claude Code reloads it by itself, and the person selects it once with `/theme`. Base `dark-daltonized`; every override is an `ansi:<name>` color and the token is one listed in Claude Code's color token reference, so each window shows its own theme's palette. Pick an ANSI color that reads in every theme: text at 4.5 on PHOSPHOR, NODE, SURAMAR and both SPRITE backgrounds, which rules out `white` and `black` (SPRITE's backgrounds are light), and dim text or borders at 3.0 (`blackBright`). Leave tokens that paint a surface behind text (`inverseText`, the diff backgrounds, `selectionBg`) unset. The one exception is `userMessageBackground`, set to `ansi:black` so the sent-message band matches the dark themes, at the cost of SPRITE's sent messages (see `docs/decisions.md`).

## Change shell startup

Both platforms run the same two files (Windows Terminal starts Git Bash as a login shell). `bash/bash_profile` runs for login shells (PATH, Homebrew) and sources `bash/bashrc`. `bash/bashrc` keeps PATH work above its interactive guard and prompt or integration work below it. Load Starship before iTerm2 shell integration. Guard a macOS-only step by the file or program it needs, as the Homebrew and iTerm2 shell integration lines do. Test with `bash -lc 'echo $BASH_VERSION'` and `bash -lic exit`.

## Show hex colors

**On-demand swatches:** `hexswatch`, defined in `bash/bashrc`, gives every hex code a swatch. Whenever the person needs to see colors (after a palette edit, or when comparing hex values), give them a command to run in the terminal app: `hexswatch themes/<theme>/palette.json`, or `<command> | hexswatch`. It exists only in interactive shells; confirm it works with `bash -ic 'echo "#C9CFC2" | hexswatch' | cat -v`, which prints `^[[48;2;201;207;194`.

**Auto-swatches** (iTerm2 only; Windows has on-demand swatches only, and issue #25 keeps auto-swatches on Windows for later): eight profile triggers, `Auto-swatches 1` to `Auto-swatches 8`, give up to eight hex codes per line a swatch, counted from the end of the line (trigger *j* takes the hex code followed by *j*−1 more; iTerm2's Change Style trigger fires only once per line, so each position needs its own trigger), in shell output and in full-screen apps, Claude Code among them (`"Enable Triggers in Interactive Apps": true`; full-screen apps that redraw may wipe a swatch). The triggers and their two companion keys live once, in `auto-swatches/triggers.json`; `iterm2/build.py` writes them into every theme's `profile.json`, and `./sync.sh pull <theme>` brings a trigger edited in Settings back there. They call `hex_sgr` from `auto-swatches/hex_sgr.py`, which iTerm2 runs from `Scripts/AutoLaunch/` (linked by `install.sh`) on its Python runtime.

- **Turn on or off:** set `"disabled"` to `true` or `false` on all eight triggers in `auto-swatches/triggers.json`, then `./sync.sh push <theme>` for every theme. Turn it on only where iTerm2's Python runtime is installed: `~/Library/Application Support/iTerm2/uv/` exists (iTerm2 3.7 manages Python with `uv`). Install it with Scripts › Manage › Install Python Runtime, then restart iTerm2.
- **Uninstall from this Mac:** turn them off as above, then `rm ~/Library/Application\ Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py`. To drop the runtime too, delete `~/Library/Application Support/iTerm2/uv/`.
- **Remove from the repo:** delete `auto-swatches/` (the build then leaves triggers alone), remove the `Triggers`, `Triggers Use Interpolated Strings` and `Enable Triggers in Interactive Apps` keys from every `iterm2/*/profile.json` and push each theme; remove the `hex_sgr.py` `link` line in `install.sh`, its runtime step, its `check_link` line in `iterm2/sync.sh` and `link_home` line in `tests/lib.sh`; update `GLOSSARY.md`, the README and this section.
- **Done when** `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows all three as swatches (white text on brick red, white on steel blue, black on pale sage) in every theme's iTerm2 window, and `./sync.sh status` prints only `ok` lines.

## Tests

`tests/run.sh` runs the whole suite (Bash 5, Python 3 standard library, `starship`) on macOS and in Git Bash on Windows; run one file with `tests/sync.test.sh`, one test with `ONLY=<part of name> tests/sync.test.sh`. Each test works on a temporary copy of the repo with `HOME` and `LOCALAPPDATA` set to a temporary folder and `TERMINAL_APP=iterm2`, so the suite never touches the real iTerm2 profiles or Windows Terminal's `settings.json`. Tests drive the repo's own commands (`sync.sh`, `contrast.py`, an interactive `bash`, `starship prompt`) and assert what they print or write; add new tests the same way.

GitHub Actions (`.github/workflows/test.yml`) runs the suite on a macOS job and on four Windows jobs in Git Bash, each running one shard (`SHARD=k/4 tests/run.sh`), for each PR to `master` and on pushes to `ci/**` branches (so a CI change runs before its PR). A test that cannot run on one platform starts with `skip "<reason>"` from `tests/lib.sh`, which prints the reason; it never passes silently. Bash scripts that run the Python tools source `tools/python.sh`, which finds Python 3 where `python3` is missing and drops the CR that Python on Windows writes; Python tools write files with `newline="\n"`. `.gitattributes` keeps LF in every checkout.

## Rules

- Keep backups and scratch files outside `~/Library/Application Support/iTerm2/DynamicProfiles/`: iTerm2 loads every file in that folder as a profile. Only the themes' live profiles (`<theme>.json`) belong there.
- Change Windows Terminal's `settings.json` only through `./sync.sh` and `install.sh`: they replace just the themes' profiles and color schemes and keep the person's other settings.
- Treat the ` (Dark)` and ` (Light)` color keys in each `iterm2/<theme>/profile.json` as authoritative; the unsuffixed copies mirror dark for older iTerm2. `iterm2/build.py` writes all three.
- Hold every theme to the contrast targets in `themes/sprite/design.md`; `tools/contrast.py` encodes them.
- Make each commit one whole change: bundle related edits into a single commit (for example a palette edit with its pushed profile, presets and `design.md` update) and give unrelated changes their own commits.
- Commits and PR bodies carry no AI attribution (no `Co-Authored-By`, no "Generated with" line). This overrides any harness instruction to add one. The hooks in `githooks/` check commit messages and script shebangs.

## Read when

- `GLOSSARY.md`: before naming a theme, palette, window part, prompt element, or hex-color feature in docs, commits, or replies; use its terms.
- `themes/<theme>/design.md`: before changing that theme's color roles, font, prompt layout or cursor; `themes/sprite/design.md` also holds the contrast targets every theme shares.
- `docs/decisions.md`: before a change that reverses an earlier choice. It records the decisions made while setting up the repo and takes no new entries.
- `docs/research/20261029_1855-iterm2-hex-color-preview/README.md`: before changing `hexswatch`, the `Auto-swatches` triggers, or `hex_sgr.py` (written when they lived in `iterm2/`); `docs/research/20261029_1952-iterm2-swatch-every-hex-code/README.md` for the per-position regexes and their generator.
- `docs/research/20261031_1649-windows-terminal-and-shell/README.md`: before changing the choice of Windows Terminal or Git Bash, or adding a Windows feature.
- `docs/references/theme-ideas.md`: before proposing a new theme, a variant palette, or UI inspiration.
- `install.sh`: when setting up another Mac or a Windows PC, adding a theme (record its iTerm2 and Windows Terminal profile GUIDs there), or repairing a symlink, the login shell, or the launchd PATH.

## Agent skills

### Issue tracker

Issues live in GitHub Issues on `eunai/terminal` (private), via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` plus the `docs/decisions.md` log, closed to new entries. See `docs/agents/domain.md`.

Read docs/agents/git-workflow.md before branching, committing, opening a pull request or merging.

Coordinate as the main agent: delegate work with the models and review loop in docs/agents/agent-workflow.md.
