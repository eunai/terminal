# ~/.terminal: SPRITE terminal environment

Bash 5 shell setup plus the **SPRITE** terminal theme: iTerm2 and Starship styled after the MGS2 Otacon photo viewer ("SPRITE Ver.2.21"). This folder is the **source of truth**: `~/.bashrc`, `~/.bash_profile` and `~/.config/starship.toml` are symlinks into it. The one exception is the iTerm2 profile, which iTerm2 must own as a real file; `sync.sh` keeps that file and `iterm2/sprite.json` in step.

Every change ends the same way: `./sync.sh status` prints only `ok` lines, `python3 tools/contrast.py` prints only `ok` grades, and the change is committed.

## Change a color

1. Run `./sync.sh status`. If the profile line says `DIFFERS`, run `./sync.sh pull` to capture edits made in iTerm2's Settings window.
2. Edit the hex value in `iterm2/palette.json`, under `light` first; then re-derive the same key under `dark` by the rule in `docs/design.md` (dark is light at 90% brightness). Keys are iTerm2 color names.
3. Run `./sync.sh push`. iTerm2 reloads the profile by itself.
4. Run `python3 tools/contrast.py`. Done when every graded line reads `ok`; adjust lightness (keep the hue) until it does.

## Change other profile settings (font, blur, cursor shape)

Edit the non-color keys in `iterm2/sprite.json`, then `./sync.sh push`. If the person changed them in iTerm2's Settings window instead, run `./sync.sh pull`.

## Change the prompt

Edit `starship/starship.toml`; the next prompt picks it up. Give anything drawn directly on the terminal background an ANSI color name (`red`, `green`, `yellow`), so it follows the light/dark swap. Panels with their own `bg:` keep fixed hex. Done when `starship prompt` renders without warnings and `tools/contrast.py` grades the panels `ok`.

## Change shell startup

`bash/bash_profile` runs for login shells (PATH, Homebrew) and sources `bash/bashrc`. `bash/bashrc` keeps PATH work above its interactive guard and prompt or integration work below it. Load Starship before iTerm2 shell integration. Test with `bash -lc 'echo $BASH_VERSION'` and `bash -lic exit`.

## Rules

- Keep backups and scratch files outside `~/Library/Application Support/iTerm2/DynamicProfiles/`: iTerm2 loads every file in that folder as a profile.
- Treat the ` (Dark)` and ` (Light)` color keys in `sprite.json` as authoritative; the unsuffixed copies mirror dark for older iTerm2. `tools/build-iterm.py` writes all three.
- Hold contrast to the targets in `docs/design.md`; `tools/contrast.py` encodes them.
- Use `#!/usr/bin/env bash` in scripts; `/bin/bash` is macOS's Bash 3.2.

## Read when

- `docs/design.md`: before changing a color's role, the font, the prompt layout, or a contrast target.
- `docs/decisions.md`: before a change that reverses an earlier choice; append a dated entry after any design decision.
- `install.sh`: when setting up another Mac or repairing a symlink, the login shell, or the launchd PATH.
