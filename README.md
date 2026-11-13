# ~/.terminal: Screen terminal themes

[![Visibility](https://img.shields.io/badge/visibility-private-lightgrey?style=flat-square)](#)
[![Platform](https://img.shields.io/badge/platform-macOS-blue?style=flat-square)](docs/manual-setup.md)

My Bash 5 shell setup and terminal themes taken from screens (in games and on real displays), from game scenes and from a subject: iTerm2 profiles and Starship prompts, on macOS. **PHOSPHOR** is amber on warm black, after 1980s amber CRTs and the Pip-Boy in *Fallout: New Vegas*. From *Metal Gear Solid 2*: **SPRITE** is styled after Otacon's photo viewer; **NODE**, the default profile, after the Name Entry screen Raiden fills in at a Node. From *World of Warcraft: Legion*: **SURAMAR**, the city of Suramar at dusk, a dark theme on a mid-dark violet rather than near-black. From a subject, cherry blossom at night: **SAKURA**, blossom pink text on a plum near-black with a deep blossom pink cursor. Pick SPRITE, PHOSPHOR, SURAMAR or SAKURA per window from iTerm2's profile menu.

It needs macOS with iTerm2 and Homebrew. There is no installer: **[the manual setup guide](docs/manual-setup.md)** says how to copy one part by hand (a theme, the fonts, a prompt, the shell files, the Claude Code theme, auto-swatches) and how to set up a whole Mac as I do. [The list of changed settings](docs/changed-settings.md) says which iTerm2 settings I changed and why.

The tooling is one Python tool, `terminal-themes`, that `uv` runs from this folder with its own pinned Python; `./sync.sh`, `tools/contrast.py` and `iterm2/build.py` start it, and `uv run terminal-themes --help` lists what it does. You need it only to keep a checkout and iTerm2 in step, not to copy a part. On another platform `sync.sh` stops and changes nothing; v1.0.1 is the last version with Windows support.

<p>
  <img src="themes/sprite/sprite-reference.png" alt="SPRITE: Otacon's photo viewer, SPRITE Ver.2.21" width="49%">
  <img src="themes/node/node-reference.jpg" alt="NODE: the Name Entry screen" width="49%">
</p>
<p>
  <img src="themes/phosphor/phosphor-pipboy.jpg" alt="PHOSPHOR: the amber Pip-Boy in Fallout: New Vegas" width="49%">
  <img src="themes/phosphor/phosphor-crt.jpg" alt="PHOSPHOR: amber text on an IBM 5155 Portable PC's CRT" width="49%">
</p>

<p>
  <img src="themes/suramar/dusk-city.png" alt="SURAMAR: the city of Suramar at dusk, with the fel-green beam" width="49%">
  <img src="themes/suramar/nighthold.png" alt="SURAMAR: the Nighthold's glowing domes under the beam" width="49%">
</p>

<sub>Suramar screenshots © Blizzard Entertainment; sources in <code>themes/suramar/design.md</code>. Pip-Boy screenshot © Bethesda Softworks. IBM 5155 photo by Hubert Berberich, <a href="https://commons.wikimedia.org/wiki/File:IBM-portable-PC-09.jpg">CC BY-SA 3.0</a>, scaled down. Sources in <code>themes/phosphor/design.md</code>.</sub>

## What's here

```
AGENTS.md            instructions for coding agents (CLAUDE.md links to it)
GLOSSARY.md          the terms for themes, palettes, window parts, the prompt and hex colors
CODING_STANDARDS.md  judgement calls checked in review (the mechanical rules live in githooks/ and tests/)
sync.sh              status | pull | push [theme] for the themes' iTerm2 profiles; reference
themes/<theme>/      one folder per theme: palette.json (colors as hex),
                     starship.toml, design.md (why it looks this way), reference images
  sprite/            SPRITE (bash/bashrc loads its starship.toml in SPRITE windows)
  node/              NODE, the default profile (bash/bashrc loads its starship.toml in NODE windows;
                     ~/.config/starship.toml links to it for shells outside a theme's window)
  phosphor/          PHOSPHOR (bash/bashrc loads its starship.toml in PHOSPHOR windows)
  suramar/           SURAMAR (bash/bashrc loads its starship.toml in SURAMAR windows)
  sakura/            SAKURA (bash/bashrc loads its starship.toml in SAKURA windows)
iterm2/              build.py (palette ↔ profile), and per theme
  <theme>/           profile.json (the iTerm2 profile) and .itermcolors presets
  reference/         the reference settings: my parent profile and chosen app settings, to apply by hand
auto-swatches/       triggers.json (shared by every theme's iTerm2 profile) and hex_sgr.py (the script they call)
claude-code/         terminal.json, the Claude Code theme (~/.claude/themes/terminal.json links here)
bash/                bash_profile and bashrc (~/.bash_profile and ~/.bashrc link here)
src/terminal_themes/ the tool, terminal-themes (pyproject.toml and uv.lock pin it): sync, reference,
                     contrast, build, and theme.py (what the tool knows about a theme)
tools/               contrast.py (WCAG check per theme), platform.sh (the checks sync.sh runs first)
githooks/            commit-msg and pre-commit checks (git config core.hooksPath githooks turns them on)
tests/               run.sh runs the test suite; it works on temporary copies, never your real profiles
docs/                manual-setup.md (the setup by hand), changed-settings.md (what I changed and why),
                     decisions.md (what was chosen, when), research/ (sourced notes), references/, agents/
```

## Everyday use

Theme names are the folder names in `themes/`. With no theme, `push`, `pull` and `contrast.py` act on SPRITE; that tool default is separate from the default profile, NODE.

| I want to… | Do this |
|---|---|
| See if anything is out of sync | `./sync.sh status` (every theme) |
| Keep a change I made in iTerm2's Settings window (a Settings edit) | `./sync.sh pull <theme>`, then commit |
| Change a color | edit `themes/<theme>/palette.json`, run `./sync.sh push <theme>`, then `python3 tools/contrast.py <theme>` |
| Change the prompt | edit `themes/<theme>/starship.toml`; press Enter to see it |
| See the colors behind hex codes (On-demand swatches) | `hexswatch themes/sprite/palette.json`, or pipe any output: `cmd \| hexswatch` |
| See hex code colors without piping | Auto-swatches do it in iTerm2; see [Auto-swatches](#auto-swatches) |
| Switch light/dark | change the macOS appearance; SPRITE follows (NODE, PHOSPHOR, SURAMAR and SAKURA show their single palette in both modes) |
| Open a SPRITE, PHOSPHOR, SURAMAR or SAKURA window | iTerm2 › Profiles › SPRITE, PHOSPHOR, SURAMAR or SAKURA (new windows open as NODE, the default profile) |
| Check everything still works | `tests/run.sh` (GitHub Actions also runs it on macOS for each PR) |
| Copy one theme, a prompt or another part | [Copy one part by hand](docs/manual-setup.md#copy-one-part-by-hand) |
| Set up a new Mac | clone or copy this folder to `~/.terminal`, then [the manual setup guide](docs/manual-setup.md#set-up-a-mac-as-the-owner-does) |
| See my shared iTerm2 settings | `iterm2/reference/`, explained in [the list of changed settings](docs/changed-settings.md) |
| Refresh the reference settings after a Settings change | `./sync.sh reference`, then commit |

Commit after each change; git history is the undo button.

## Auto-swatches

Eight iTerm2 triggers, `Auto-swatches 1` to `Auto-swatches 8`, give a swatch to up to eight hex codes per line, the last eight when a line has more. They work in shell output and in full-screen apps such as Claude Code; an app that redraws the screen may wipe a swatch, and On-demand swatches (`hexswatch`) stay the reliable route. The triggers live once, in `auto-swatches/triggers.json`, and every theme's `profile.json` gets a copy when you push.

- **Needs** iTerm2's Python runtime: Scripts › Manage › Install Python Runtime, then restart iTerm2; and `hex_sgr.py` in iTerm2's `Scripts/AutoLaunch/` folder ([the manual setup guide](docs/manual-setup.md#auto-swatches)).
- **Turn off or on:** set `"disabled"` to `true` or `false` on all eight triggers in `auto-swatches/triggers.json`, then run `./sync.sh push <theme>` for every theme. They are on in this repo.
- **Check:** `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows three swatches in every theme's iTerm2 window.

## Conventions

- Terms for themes, palettes, the prompt and hex colors come from `GLOSSARY.md` (Light palette and Dimmed palette for SPRITE, NODE palette for NODE, PHOSPHOR palette for PHOSPHOR, SURAMAR palette for SURAMAR, SAKURA palette for SAKURA).
- Commit messages follow Conventional Commits (`docs(readme): …`) and carry no AI attribution; `githooks/commit-msg` rejects anything else.
- Bash scripts start with `#!/usr/bin/env bash`; `githooks/pre-commit` rejects other bash shebangs.
- `git config core.hooksPath githooks` turns the hooks on; `./sync.sh status` reports whether they are on, and accepts an absolute path to this folder's `githooks/` too, as Git worktree tools set it.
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
