# ~/.terminal

My Bash 5 shell setup and the **SPRITE** terminal theme: iTerm2 and Starship styled after Otacon's photo viewer in *Metal Gear Solid 2*.

![SPRITE Ver.2.21 reference](docs/sprite-reference.png)

## What's here

```
AGENTS.md            instructions for coding agents (CLAUDE.md links to it)
install.sh           set up a Mac from scratch; safe to re-run
sync.sh              status | pull | push for the iTerm2 profile
bash/                bash_profile and bashrc (~/.bash_profile and ~/.bashrc link here)
starship/            starship.toml (~/.config/starship.toml links here)
iterm2/              palette.json (colors as hex), sprite.json (the profile), .itermcolors presets, scripts/ (auto-swatches)
tools/               build-iterm.py (palette ↔ profile), contrast.py (WCAG check)
docs/                design.md (why it looks this way), decisions.md (what was chosen, when), research/ (sourced notes)
```

## Everyday use

| I want to… | Do this |
|---|---|
| See if anything is out of sync | `./sync.sh status` |
| Keep a change I made in iTerm2's Settings window | `./sync.sh pull`, then commit |
| Change a color | edit `iterm2/palette.json`, run `./sync.sh push`, then `python3 tools/contrast.py` |
| Change the prompt | edit `starship/starship.toml`; press Enter to see it |
| See the colors behind hex codes | `hexswatch iterm2/palette.json`, or pipe any output: `cmd \| hexswatch` |
| See hex code colors without piping (up to 8 per line) | on by default; to switch off, set `"disabled": true` on the eight `Auto-swatches` triggers in `iterm2/sprite.json`, then `./sync.sh push`; needs Scripts › Manage › Install Python Runtime |
| Switch light/dark | change macOS appearance; the theme follows |
| Set up a new Mac | clone or copy this folder to `~/.terminal`, run `./install.sh`, reboot |

Commit after each change; git history is the undo button.

## Undo it all

- **Theme:** in iTerm2 Settings → Profiles, set your original profile as default.
- **Prompt:** remove `eval "$(starship init bash)"` from `bash/bashrc`.
- **Shell:** `chsh -s /bin/zsh`. Your old `.zshrc` and `.zprofile` are untouched.
- **Older backups** from before this folder existed: `~/.config/iterm2/*.pre-*`, `~/.config/starship.toml.*`, `~/.claude/backups/settings.json.pre-bash5`, `~/.codex/config.toml.pre-bash5`.

## Good to know

- Scripts starting with `#!/bin/bash` still get macOS's Bash 3.2. Use `#!/usr/bin/env bash`.
- iTerm2 rewrites the profile file when you edit it in Settings; that's why it's synced instead of linked.
- Fonts: Share Tech Mono for text, JetBrains Mono Nerd Font for icons. See `docs/design.md`.
