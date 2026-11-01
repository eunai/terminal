# ~/.terminal: Screen terminal themes

[![Visibility](https://img.shields.io/badge/visibility-private-lightgrey?style=flat-square)](#)
[![Platform](https://img.shields.io/badge/platform-macOS%20%2B%20iTerm2-blue?style=flat-square)](install.sh)

My Bash 5 shell setup and terminal themes taken from screens, in games and on real displays: iTerm2 profiles and Starship prompts. **PHOSPHOR**, the default profile, is amber on warm black, after 1980s amber CRTs and the Pip-Boy in *Fallout: New Vegas*. From *Metal Gear Solid 2*: **SPRITE** is styled after Otacon's photo viewer; **NODE** after the Name Entry screen Raiden fills in at a Node. Pick SPRITE or NODE per window from iTerm2's profile menu.

Needs macOS, iTerm2 and Homebrew; `install.sh` installs the rest (Bash 5, Starship, bash-completion, the fonts).

<p>
  <img src="themes/sprite/sprite-reference.png" alt="SPRITE: Otacon's photo viewer, SPRITE Ver.2.21" width="49%">
  <img src="themes/node/node-reference.jpg" alt="NODE: the Name Entry screen" width="49%">
</p>
<p>
  <img src="themes/phosphor/phosphor-pipboy.jpg" alt="PHOSPHOR: the amber Pip-Boy in Fallout: New Vegas" width="49%">
  <img src="themes/phosphor/phosphor-crt.jpg" alt="PHOSPHOR: amber text on an IBM 5155 Portable PC's CRT" width="49%">
</p>

<sub>Pip-Boy screenshot © Bethesda Softworks. IBM 5155 photo by Hubert Berberich, <a href="https://commons.wikimedia.org/wiki/File:IBM-portable-PC-09.jpg">CC BY-SA 3.0</a>, scaled down. Sources in <code>themes/phosphor/design.md</code>.</sub>

## What's here

```
AGENTS.md            instructions for coding agents (CLAUDE.md links to it)
GLOSSARY.md          the terms for themes, palettes, window parts, the prompt and hex colors
CODING_STANDARDS.md  judgement calls checked in review (the mechanical rules live in githooks/ and tests/)
install.sh           set up a Mac (in Terminal) or a Windows PC (in Git Bash) from scratch; safe to re-run
sync.sh              status | pull | push [theme] for the terminal app's profiles (macOS: iTerm2)
themes/<theme>/      one folder per theme, shared by every platform: palette.json (colors as hex),
                     starship.toml, design.md (why it looks this way), reference images
  sprite/            SPRITE (bash/bashrc loads its starship.toml in SPRITE windows)
  node/              NODE (bash/bashrc loads its starship.toml in NODE windows)
  phosphor/          PHOSPHOR, the default profile (bash/bashrc loads its starship.toml in PHOSPHOR windows;
                     ~/.config/starship.toml links to it for shells outside a theme's window)
iterm2/              build.py (palette ↔ profile), sync.sh (iTerm2's part of ./sync.sh), and per theme
  <theme>/           profile.json (the iTerm2 profile) and .itermcolors presets
auto-swatches/       triggers.json (shared by every theme's profile) and hex_sgr.py (the script they call)
bash/                bash_profile and bashrc (~/.bash_profile and ~/.bashrc link here)
tools/               contrast.py (WCAG check per theme), theme.py (what the tools know about a theme)
githooks/            commit-msg and pre-commit checks; install.sh turns them on
tests/               run.sh runs the test suite; it works on temporary copies, never your real profiles
docs/                decisions.md (what was chosen, when), research/ (sourced notes), references/, agents/
```

## Everyday use

Theme names are the folder names in `themes/`. With no theme, `push`, `pull` and `contrast.py` act on SPRITE; that tool default is separate from the default profile, PHOSPHOR.

| I want to… | Do this |
|---|---|
| See if anything is out of sync | `./sync.sh status` (every theme) |
| Keep a change I made in iTerm2's Settings window (a Settings edit) | `./sync.sh pull <theme>`, then commit |
| Change a color | edit `themes/<theme>/palette.json`, run `./sync.sh push <theme>`, then `python3 tools/contrast.py <theme>` |
| Change the prompt | edit `themes/<theme>/starship.toml`; press Enter to see it |
| See the colors behind hex codes (On-demand swatches) | `hexswatch themes/sprite/palette.json`, or pipe any output: `cmd \| hexswatch` |
| See hex code colors without piping | Auto-swatches do it; see [Auto-swatches](#auto-swatches) |
| Switch light/dark | change macOS appearance; SPRITE follows (NODE and PHOSPHOR show their single palette in both modes) |
| Open a SPRITE or NODE window | iTerm2 › Profiles › SPRITE Ver.2.21 or NODE (new windows open as PHOSPHOR, the default profile) |
| Check everything still works | `tests/run.sh` (GitHub Actions also runs it on macOS and Windows for each PR) |
| Set up a new Mac | clone or copy this folder to `~/.terminal`, run `./install.sh`, reboot |
| Set up a Windows PC | turn on Developer Mode, clone this folder to `~/.terminal`, run `./install.sh` in Git Bash, restart Windows Terminal |

Commit after each change; git history is the undo button.

## Auto-swatches

Eight iTerm2 triggers, `Auto-swatches 1` to `Auto-swatches 8`, give a swatch to up to eight hex codes per line, the last eight when a line has more. They work in shell output and in full-screen apps such as Claude Code; an app that redraws the screen may wipe a swatch, and On-demand swatches (`hexswatch`) stay the reliable route. The triggers live once, in `auto-swatches/triggers.json`, and every theme's `profile.json` gets a copy when you push.

- **Needs** iTerm2's Python runtime: Scripts › Manage › Install Python Runtime, then restart iTerm2. `install.sh` tells you if it is missing.
- **Turn off or on:** set `"disabled"` to `true` or `false` on all eight triggers in `auto-swatches/triggers.json`, then run `./sync.sh push <theme>` for every theme. They are on in this repo.
- **Check:** `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows three swatches in every theme's window.

## Conventions

- Terms for themes, palettes, the prompt and hex colors come from `GLOSSARY.md` (Light palette and Dimmed palette for SPRITE, NODE palette for NODE, PHOSPHOR palette for PHOSPHOR).
- Commit messages follow Conventional Commits (`docs(readme): …`) and carry no AI attribution; `githooks/commit-msg` rejects anything else.
- Bash scripts start with `#!/usr/bin/env bash`; `githooks/pre-commit` rejects other bash shebangs.
- `install.sh` turns the hooks on (`git config core.hooksPath githooks`); `./sync.sh status` reports whether they are on.
- Review also reads `CODING_STANDARDS.md` for the judgement calls no hook can check.

## Undo it all

- **Themes:** in iTerm2 Settings → Profiles, set your original profile as default.
- **Prompt:** remove `eval "$(starship init bash)"` from `bash/bashrc`.
- **Shell:** `chsh -s /bin/zsh`. Your old `.zshrc` and `.zprofile` are untouched.
- **Older backups** from before this folder existed: `~/.config/iterm2/*.pre-*`, `~/.config/starship.toml.*`, `~/.claude/backups/settings.json.pre-bash5`, `~/.codex/config.toml.pre-bash5`.

## Good to know

- Scripts starting with `#!/bin/bash` still get macOS's Bash 3.2, which is why the pre-commit hook asks for `#!/usr/bin/env bash`.
- iTerm2 rewrites a profile file when you edit it in Settings; that's why profiles are synced instead of linked.
- Fonts: Share Tech Mono for text, JetBrains Mono Nerd Font for icons. See `themes/sprite/design.md`.
