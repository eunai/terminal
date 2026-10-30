# ~/.terminal: MGS2 terminal themes

My Bash 5 shell setup and terminal themes taken from screens in *Metal Gear Solid 2*: iTerm2 profiles and Starship prompts. **SPRITE**, the default, is styled after Otacon's photo viewer; **NODE** after the Name Entry screen Raiden fills in at a Node. Pick NODE per window from iTerm2's profile menu.

![SPRITE Ver.2.21 reference](themes/sprite/sprite-reference.png)

## What's here

```
AGENTS.md            instructions for coding agents (CLAUDE.md links to it)
install.sh           set up a Mac from scratch; safe to re-run
sync.sh              status | pull | push [theme] for the iTerm2 profiles
themes/<theme>/      one folder per theme: profile.json (the iTerm2 profile), palette.json (colors as hex),
                     .itermcolors presets, starship.toml, design.md (why it looks this way), reference images
  sprite/            SPRITE (~/.config/starship.toml links to its starship.toml)
  node/              NODE (bash/bashrc loads its starship.toml in NODE windows)
auto-swatches/       triggers.json (shared by every theme's profile) and hex_sgr.py (the script they call)
bash/                bash_profile and bashrc (~/.bash_profile and ~/.bashrc link here)
tools/               build-iterm.py (palette ↔ profile), contrast.py (WCAG check per theme)
tests/               run.sh runs the test suite; it works on temporary copies, never your real profiles
docs/                decisions.md (what was chosen, when), research/ (sourced notes), references/
```

## Everyday use

Theme names are the folder names in `themes/`. With no theme, `push`, `pull` and `contrast.py` act on SPRITE.

| I want to… | Do this |
|---|---|
| See if anything is out of sync | `./sync.sh status` (every theme) |
| Keep a change I made in iTerm2's Settings window | `./sync.sh pull <theme>`, then commit |
| Change a color | edit `themes/<theme>/palette.json`, run `./sync.sh push <theme>`, then `python3 tools/contrast.py <theme>` |
| Change the prompt | edit `themes/<theme>/starship.toml`; press Enter to see it |
| See the colors behind hex codes | `hexswatch themes/sprite/palette.json`, or pipe any output: `cmd \| hexswatch` |
| See hex code colors without piping (up to 8 per line) | on by default; to switch off, set `"disabled": true` on the eight triggers in `auto-swatches/triggers.json`, then `./sync.sh push <theme>` for each theme; needs Scripts › Manage › Install Python Runtime |
| Switch light/dark | change macOS appearance; SPRITE follows (NODE shows the NODE palette in both modes) |
| Open a NODE window | iTerm2 › Profiles › NODE (new windows still open as SPRITE) |
| Check everything still works | `tests/run.sh` |
| Set up a new Mac | clone or copy this folder to `~/.terminal`, run `./install.sh`, reboot |

Commit after each change; git history is the undo button.

## Undo it all

- **Themes:** in iTerm2 Settings → Profiles, set your original profile as default.
- **Prompt:** remove `eval "$(starship init bash)"` from `bash/bashrc`.
- **Shell:** `chsh -s /bin/zsh`. Your old `.zshrc` and `.zprofile` are untouched.
- **Older backups** from before this folder existed: `~/.config/iterm2/*.pre-*`, `~/.config/starship.toml.*`, `~/.claude/backups/settings.json.pre-bash5`, `~/.codex/config.toml.pre-bash5`.

## Good to know

- Scripts starting with `#!/bin/bash` still get macOS's Bash 3.2. Use `#!/usr/bin/env bash`.
- iTerm2 rewrites a profile file when you edit it in Settings; that's why profiles are synced instead of linked.
- Fonts: Share Tech Mono for text, JetBrains Mono Nerd Font for icons. See `themes/sprite/design.md`.
