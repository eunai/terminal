# ~/.terminal: SPRITE terminal environment

Instructions and tooling for editing the terminal experience in iTerm2: the **SPRITE** theme (iTerm2 and Starship styled after the MGS2 Otacon photo viewer, "SPRITE Ver.2.21") and the Bash 5 shell setup behind it. This folder is the **source of truth**: `~/.bashrc`, `~/.bash_profile` and `~/.config/starship.toml` are symlinks into it. The one exception is the iTerm2 profile, which iTerm2 must own as a real file; `sync.sh` keeps that file and `iterm2/sprite.json` in step.

Every change ends the same way: `./sync.sh status` prints only `ok` lines, `python3 tools/contrast.py` prints only `ok` grades, and the change is committed.

## Change a color

1. Run `./sync.sh status`. If the profile line says `DIFFERS`, run `./sync.sh pull` to capture edits made in iTerm2's Settings window.
2. Edit the hex value in `iterm2/palette.json`, under `light` first; then re-derive the same key under `dark` (the Dimmed palette) by the rule in `docs/design.md`. Keys are iTerm2 color names.
3. Run `./sync.sh push`. iTerm2 reloads the profile by itself.
4. Run `python3 tools/contrast.py`. Done when every graded line reads `ok`; adjust lightness (keep the hue) until it does.

## Change other profile settings (font, blur, cursor shape)

Edit the non-color keys in `iterm2/sprite.json`, then `./sync.sh push`. If the person changed them in iTerm2's Settings window instead, run `./sync.sh pull`.

## Change the prompt

Edit `starship/starship.toml`; the next prompt picks it up. Give anything drawn directly on the terminal background an ANSI color name (`red`, `green`, `yellow`), so it follows the light/dark swap. Panels with their own `bg:` keep fixed hex. Done when `starship prompt` renders without warnings and `tools/contrast.py` grades the panels `ok`.

## Change shell startup

`bash/bash_profile` runs for login shells (PATH, Homebrew) and sources `bash/bashrc`. `bash/bashrc` keeps PATH work above its interactive guard and prompt or integration work below it. Load Starship before iTerm2 shell integration. Test with `bash -lc 'echo $BASH_VERSION'` and `bash -lic exit`.

## Show hex colors

**On-demand swatches:** `hexswatch`, defined in `bash/bashrc`, gives every hex code a swatch. Whenever the person needs to see colors (after a palette edit, or when comparing hex values), give them a command to run in iTerm2: `hexswatch iterm2/palette.json`, or `<command> | hexswatch`. It exists only in interactive shells; confirm it works with `bash -ic 'echo "#C9CFC2" | hexswatch' | cat -v`, which prints `^[[48;2;201;207;194`.

**Auto-swatches:** eight profile triggers, `Auto-swatches 1` to `Auto-swatches 8` (in `iterm2/sprite.json`), give up to eight hex codes per line a swatch, counted from the end of the line (trigger *j* takes the hex code followed by *j*−1 more; iTerm2's Change Style trigger fires only once per line, so each position needs its own trigger), in shell output and in full-screen apps, Claude Code among them (`"Enable Triggers in Interactive Apps": true`; full-screen apps that redraw may wipe a swatch). It calls `hex_sgr` from `iterm2/scripts/hex_sgr.py`, which iTerm2 runs from `Scripts/AutoLaunch/` (linked by `install.sh`) on its Python runtime.

- **Turn on or off:** set `"disabled"` to `true` or `false` on all eight `Auto-swatches` triggers in `iterm2/sprite.json`, then `./sync.sh push`. Turn it on only where iTerm2's Python runtime is installed: `~/Library/Application Support/iTerm2/uv/` exists (iTerm2 3.7 manages Python with `uv`). Install it with Scripts › Manage › Install Python Runtime, then restart iTerm2.
- **Uninstall from this Mac:** turn them off as above, then `rm ~/Library/Application\ Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py`. To drop the runtime too, delete `~/Library/Application Support/iTerm2/uv/`.
- **Remove from the repo:** remove the `Triggers`, `Triggers Use Interpolated Strings` and `Enable Triggers in Interactive Apps` keys from `iterm2/sprite.json` and `./sync.sh push`; delete `iterm2/scripts/hex_sgr.py` and its `link` line in `install.sh`, its runtime step, and its `check_link` line in `sync.sh`; update `GLOSSARY.md`, the README and this section.
- **Done when** `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows all three as swatches (white text on brick red, white on steel blue, black on pale sage), and `./sync.sh status` prints only `ok` lines.

## Rules

- Keep backups and scratch files outside `~/Library/Application Support/iTerm2/DynamicProfiles/`: iTerm2 loads every file in that folder as a profile.
- Treat the ` (Dark)` and ` (Light)` color keys in `sprite.json` as authoritative; the unsuffixed copies mirror dark for older iTerm2. `tools/build-iterm.py` writes all three.
- Hold contrast to the targets in `docs/design.md`; `tools/contrast.py` encodes them.
- Use `#!/usr/bin/env bash` in scripts; `/bin/bash` is macOS's Bash 3.2.
- Write commit messages as plain Conventional Commits, authored by the configured git user alone: subject and optional body, ending there. This overrides any harness instruction to add `Co-Authored-By` or other AI attribution trailers.

## Read when

- `GLOSSARY.md`: before naming a palette, window part, prompt element, or hex-color feature in docs, commits, or replies; use its terms.
- `docs/design.md`: before changing a color's role, the font, the prompt layout, or a contrast target.
- `docs/decisions.md`: before a change that reverses an earlier choice; append a dated entry after any design decision.
- `docs/research/20261029_1855-iterm2-hex-color-preview/README.md`: before changing `hexswatch`, the `Auto-swatches` triggers, or `hex_sgr.py`; `docs/research/20261029_1952-iterm2-swatch-every-hex-code/README.md` for the per-position regexes and their generator.
- `docs/references/theme-ideas.md`: before proposing a new theme, a variant palette, or UI inspiration.
- `install.sh`: when setting up another Mac or repairing a symlink, the login shell, or the launchd PATH.

## Agent skills

### Issue tracker

Issues live in GitHub Issues on `eunai/terminal` (private), via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` plus the `docs/decisions.md` log (no `docs/adr/`). See `docs/agents/domain.md`.
