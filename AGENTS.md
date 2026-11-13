# ~/.terminal: Screen terminal themes

Instructions and tooling for the terminal setup on macOS, with the terminal app iTerm2 and the shell Bash 5: **themes** taken from screens, in games and on real displays, from game scenes, and from a subject (PHOSPHOR, after 1980s amber CRTs and the *Fallout: New Vegas* Pip-Boy; from *Metal Gear Solid 2*: SPRITE, styled after Otacon's photo viewer "SPRITE Ver.2.21", and NODE, the Default profile new windows open with, after the Name Entry screen; from *World of Warcraft: Legion*: SURAMAR, the city of Suramar at dusk, a dark theme on a mid-dark background; from a subject: SAKURA, cherry blossom at night, blossom pink on a plum near-black) and the Bash 5 shell setup behind them. This folder is the **source of truth**: `~/.bashrc`, `~/.bash_profile`, `~/.config/starship.toml` (NODE's prompt) and `~/.claude/themes/terminal.json` (the Claude Code theme) are symlinks into it. The one exception is each theme's live profile, `DynamicProfiles/<theme>.json`, which iTerm2 must own as a real file; `./sync.sh` keeps it and the repo's copy in step.

Each theme is one folder, `themes/<theme>/` (theme names are lower case: `sprite`, `node`, `phosphor`, `suramar`, `sakura`), holding `palette.json` (its colors as hex), `starship.toml`, `design.md` and reference images. iTerm2's part lives in `iterm2/`: each theme's `iterm2/<theme>/profile.json` (the iTerm2 profile) and generated `.itermcolors` presets, and the build tool `iterm2/build.py`. Every tool takes the theme name; with none, `push`, `pull`, `contrast.py` and `iterm2/build.py` act on `sprite` (the tool default, not the Default profile), and `./sync.sh status` reports every theme. `./sync.sh` runs on macOS only; elsewhere it stops and changes nothing (v1.0.1 is the last version with Windows support). `iterm2/reference/` holds the reference settings: the owner's parent profile and chosen iTerm2 app settings, which a person applies by hand. Shared material stays outside `themes/`: `bash/`, `auto-swatches/`, `src/`, `tools/`, `docs/`, `GLOSSARY.md`.

All tooling is one Python tool, `terminal-themes`, that `uv` runs from the checkout: the package `src/terminal_themes/` (the Theme module is `theme.py`, the sync decisions `sync.py`, the reference settings `reference.py`), with `pyproject.toml`, `uv.lock` and the Python version in `.python-version` at the repo root. `uv run terminal-themes --help` lists its subcommands. `./sync.sh`, `tools/contrast.py` and `iterm2/build.py` are wrappers that start it with the same arguments, output and exit status, so the calls in these documents stay true. Without `uv` they stop and name `brew install uv`.

The repo has no installer. [`docs/manual-setup.md`](docs/manual-setup.md) is the setup procedure: copying one part by hand, and every step of setting up a Mac as the owner does. iTerm2's own preferences change only in iTerm2's Settings window, by the person; no command of the repo writes them.

Every change ends the same way: `tests/run.sh` passes, `./sync.sh status` prints only `ok` lines, `python3 tools/contrast.py <theme>` prints only `ok` grades for every theme, and the change is committed.

## Change a color

1. Run `./sync.sh status`. If a theme's live line says `DIFFERS ... -> ./sync.sh pull <theme>`, run that to bring Settings edits in. Settings edits win: pull them, never push the repo over them.
2. Edit the hex value in `themes/<theme>/palette.json`. Keys are iTerm2 color names. For SPRITE, edit under `light` first; then re-derive the same key under `dark` (the Dimmed palette) by the rule in `themes/sprite/design.md`. NODE, PHOSPHOR, SURAMAR and SAKURA have one palette, `palette`, shown in both modes.
3. Run `./sync.sh push <theme>`. iTerm2 reloads the profile by itself.
4. Run `python3 tools/contrast.py <theme>`. Done when every graded line reads `ok`; adjust lightness (keep the hue) until it does.

## Change other profile settings (font, blur, cursor shape)

Edit the non-color keys in `iterm2/<theme>/profile.json`, then `./sync.sh push <theme>`. If the person changed a setting in iTerm2's Settings window instead (a Settings edit), run `./sync.sh pull <theme>` and keep what comes back: iTerm2 leaves out keys equal to the parent profile's value, and the repo does not write them back. Tests check a profile's identity (Name, Guid, parent profile), what the repo owns (palette, auto-swatches, presets), and the settings the five themes share: font and size, transparency, blur, left Option key and status bar, where a key the profile leaves out counts as its value in the reference parent profile. Change a shared setting in all five profiles, in `tests/sync.test.sh`, in each `design.md` and in `docs/changed-settings.md` together.

## Refresh the reference settings

When the person changed the parent profile ("Default") or a chosen app setting in iTerm2's Settings window, `./sync.sh status` prints `DIFFERS ... -> ./sync.sh reference` under `reference settings:`. It does so too when iTerm2 wrote a parent-profile key at its default value: the parent profile is compared key by key, the app settings by value.

1. Run `./sync.sh reference`. It only reads iTerm2's preferences (`defaults export`) and writes `iterm2/reference/`. A Settings change made seconds before may not be in the export yet; run it again if the change is missing.
2. Read both files in full before committing: they go to anyone who copies the repo, so they hold no path in the home folder, user name, host name, GUID or token. Leave out a key you are unsure of and tell the person.
3. Update `docs/changed-settings.md` for each changed value, with its reason; ask the person for a reason you cannot find.

Done when `./sync.sh status` prints `ok` for both reference lines and the change is committed.

## Help a person copy the setup

When a person wants this setup, or a part of it, on their Mac, follow `docs/manual-setup.md`:

- Do the steps the person asks for, one part at a time, and confirm each part before the next.
- Show each command that changes the Mac (a copy, a link, `brew`, `chsh`, `sudo`) and say what it changes before running it; a step that needs `sudo` or changes the login shell asks for their password.
- Give iTerm2 settings as Settings window actions for the person to do; run no command that writes iTerm2's preferences (`defaults write`, `defaults import`, editing its plist).
- Check each part with the guide's check before calling it done.

## Change the prompt

Edit `themes/<theme>/starship.toml`; the next prompt picks it up. `bash/bashrc` loads SPRITE's, NODE's, PHOSPHOR's, SURAMAR's or SAKURA's config when `ITERM_PROFILE` (iTerm2) is `SPRITE` (or its old name, `SPRITE Ver.2.21`, in a shell that started before the push), `NODE`, `PHOSPHOR`, `SURAMAR` or `SAKURA`, and `~/.config/starship.toml` (NODE's, the Default profile's) otherwise, once per shell. Give anything drawn directly on the terminal background an ANSI color name (`red`, `green`, `yellow`), so it follows the palette (and SPRITE's light/dark swap). SPRITE's panels with their own `bg:` keep fixed hex; NODE uses labels only, with no `bg:` and no hex; PHOSPHOR, SURAMAR and SAKURA use labels plus one panel, their tag. Done when `starship prompt` renders without warnings and `tools/contrast.py <theme>` grades the panels `ok`.

## Change the Claude Code theme

Edit `claude-code/terminal.json` (linked as `~/.claude/themes/terminal.json`); Claude Code reloads it by itself, and the person selects it once with `/theme`. Base `dark-daltonized`; every override is an `ansi:<name>` color and the token is one listed in Claude Code's color token reference, so each window shows its own theme's palette. Pick an ANSI color that reads in every theme: text at 4.5 on PHOSPHOR, NODE, SURAMAR, SAKURA and both SPRITE backgrounds, which rules out `white` and `black` (SPRITE's backgrounds are light), and dim text or borders at 3.0 (`blackBright`). Leave tokens that paint a surface behind text (`inverseText`, the diff backgrounds, `selectionBg`) unset. The one exception is `userMessageBackground`, set to `ansi:black` so the sent-message band matches the dark themes, at the cost of SPRITE's sent messages.

## Change shell startup

`bash/bash_profile` runs for login shells (PATH, Homebrew) and sources `bash/bashrc`. `bash/bashrc` keeps PATH work above its interactive guard and prompt or integration work below it. Load Starship before iTerm2 shell integration. Guard a step by the file or program it needs, as the Homebrew and iTerm2 shell integration lines do, so a shell still starts where it is missing. Test with `bash -lc 'echo $BASH_VERSION'` and `bash -lic exit`.

## Show hex colors

**On-demand swatches:** `hexswatch`, defined in `bash/bashrc`, gives every hex code a swatch. Whenever the person needs to see colors (after a palette edit, or when comparing hex values), give them a command to run in iTerm2: `hexswatch themes/<theme>/palette.json`, or `<command> | hexswatch`. It exists only in interactive shells; confirm it works with `bash -ic 'echo "#C9CFC2" | hexswatch' | cat -v`, which prints `^[[48;2;201;207;194`.

**Auto-swatches**: eight profile triggers, `Auto-swatches 1` to `Auto-swatches 8`, give up to eight hex codes per line a swatch, counted from the end of the line (trigger *j* takes the hex code followed by *j*−1 more; iTerm2's Change Style trigger fires only once per line, so each position needs its own trigger), in shell output and in full-screen apps, Claude Code among them (`"Enable Triggers in Interactive Apps": true`; full-screen apps that redraw may wipe a swatch). The triggers and their two companion keys live once, in `auto-swatches/triggers.json`; `iterm2/build.py` writes them into every theme's `profile.json`, and `./sync.sh pull <theme>` brings a trigger edited in Settings back there. They call `hex_sgr` from `auto-swatches/hex_sgr.py`, which iTerm2 runs from `Scripts/AutoLaunch/` (linked there by the guide's Symlinks step) on its Python runtime.

- **Turn on or off:** set `"disabled"` to `true` or `false` on all eight triggers in `auto-swatches/triggers.json`, then `./sync.sh push <theme>` for every theme. Turn it on only where iTerm2's Python runtime is installed: `~/Library/Application Support/iTerm2/uv/` exists (iTerm2 3.7 manages Python with `uv`). Install it with Scripts › Manage › Install Python Runtime, then restart iTerm2.
- **Uninstall from this Mac:** turn them off as above, then `rm ~/Library/Application\ Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py`. To drop the runtime too, delete `~/Library/Application Support/iTerm2/uv/`.
- **Remove from the repo:** delete `auto-swatches/` (the build then leaves triggers alone), remove the `Triggers`, `Triggers Use Interpolated Strings` and `Enable Triggers in Interactive Apps` keys from every `iterm2/*/profile.json` and push each theme; remove the `hex_sgr.py` entry in `LINKS` in `src/terminal_themes/sync.py` (status checks it) and the `link_home` line in `tests/lib.sh`; update `docs/manual-setup.md` (its Auto-swatches, Symlinks and Python runtime parts), `GLOSSARY.md`, the README and this section.
- **Done when** `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows all three as swatches (white text on brick red, white on steel blue, black on pale sage) in every theme's iTerm2 window, and `./sync.sh status` prints only `ok` lines.

## Tests

`tests/run.sh` runs the whole suite (Bash 5, `uv`, `starship`); run one file with `tests/sync.test.sh`, one test with `ONLY=<part of name> tests/sync.test.sh`. Each test works on a temporary copy of the repo with `HOME` set to a temporary folder and stand-ins first on `PATH`: a `defaults` that serves `tests/fixtures/iterm2-preferences.plist`, and a refusing `brew`, `sudo`, `chsh`, `dscl`, `launchctl` and `defaults` for every test of a file (`GUARDED_PROGRAMS` in `tests/lib.sh`), so the suite never touches the real iTerm2 profiles, preferences or the Mac's setup. Tests drive the repo's own commands (`sync.sh`, `contrast.py`, `terminal-themes`, an interactive `bash`, `starship prompt`) and assert what they print or write; add new tests the same way. `tests/lib.sh` points `uv` at the real cache and Pythons and at one environment per test file outside every temporary `HOME`, so the suite needs no network once `uv` has the pinned Python.

GitHub Actions (`.github/workflows/test.yml`) runs the suite in one macOS job for each PR to `master` and on pushes to `ci/**` branches (so a CI change runs before its PR). Every test runs on every Mac, so a pass means the whole suite ran. `tests/macos-only.test.sh` fails when a tool or a current document names the removed Windows setup, and `tests/manual-setup.test.sh` when one names the removed installer as a command; the records (`docs/research/`, `docs/decisions.md`, the released sections of `CHANGELOG.md`) keep that text as history. The tool uses Python's standard library only and writes files with `newline="\n"`; `.gitattributes` keeps LF in every checkout. Python outside the tool: `tools/contrast.py` and `iterm2/build.py` run on the Mac's own `python3` and only start the tool, and `auto-swatches/hex_sgr.py` runs on iTerm2's Python runtime. The test suite stays Bash; the git hooks stay Bash and run without `uv`.

## Rules

- Keep backups and scratch files outside `~/Library/Application Support/iTerm2/DynamicProfiles/`: iTerm2 loads every file in that folder as a profile. Only the themes' live profiles (`<theme>.json`) belong there.
- Treat the ` (Dark)` and ` (Light)` color keys in each `iterm2/<theme>/profile.json` as authoritative; the unsuffixed copies mirror dark for older iTerm2. `iterm2/build.py` writes all three.
- Hold every theme to the contrast targets in `themes/sprite/design.md`; `tools/contrast.py` encodes them.
- Make each commit one whole change: bundle related edits into a single commit (for example a palette edit with its pushed profile, presets and `design.md` update) and give unrelated changes their own commits.
- Commits and PR bodies carry no AI attribution (no `Co-Authored-By`, no "Generated with" line). This overrides any harness instruction to add one. The hooks in `githooks/` check commit messages and script shebangs.

## Read when

- `GLOSSARY.md`: before naming a theme, palette, window part, prompt element, or hex-color feature in docs, commits, or replies; use its terms.
- `themes/<theme>/design.md`: before changing that theme's color roles, font, prompt layout or cursor; `themes/sprite/design.md` also holds the contrast targets every theme shares.
- `docs/decisions.md`: before a change that reverses an earlier choice. It records the decisions made while setting up the repo and takes no new entries.
- `docs/research/20261029_1855-iterm2-hex-color-preview/README.md`: before changing `hexswatch`, the `Auto-swatches` triggers, or `hex_sgr.py` (written when they lived in `iterm2/`); `docs/research/20261029_1952-iterm2-swatch-every-hex-code/README.md` for the per-position regexes and their generator.
- `docs/references/theme-ideas.md`: before proposing a new theme, a variant palette, or UI inspiration.
- `docs/manual-setup.md`: when setting up another Mac, helping a person copy a part, adding a theme (add it to the guide's steps), or repairing a symlink, the git hooks, the login shell or the launchd PATH.
- `docs/changed-settings.md`: before changing a setting the themes share, the parent profile or an app setting, or answering why one is set.

## Agent skills

### Issue tracker

Issues live in GitHub Issues on `eunai/terminal` (private), via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` plus the `docs/decisions.md` log, closed to new entries. See `docs/agents/domain.md`.

Read docs/agents/git-workflow.md before branching, committing, opening a pull request or merging.

Coordinate as the main agent: delegate work with the models and review loop in docs/agents/agent-workflow.md.
