# ~/.terminal: Screen terminal themes

[![Visibility](https://img.shields.io/badge/visibility-private-lightgrey?style=flat-square)](#)
[![Platform](https://img.shields.io/badge/platform-macOS%20%2B%20Windows-blue?style=flat-square)](install.sh)

My Bash 5 shell setup and terminal themes taken from screens (in games and on real displays) and from game scenes: terminal app profiles and Starship prompts, the same on macOS (iTerm2) and Windows (Windows Terminal, with Bash in Git Bash). **PHOSPHOR**, the default profile, is amber on warm black, after 1980s amber CRTs and the Pip-Boy in *Fallout: New Vegas*. From *Metal Gear Solid 2*: **SPRITE** is styled after Otacon's photo viewer; **NODE** after the Name Entry screen Raiden fills in at a Node. From *World of Warcraft: Legion*: **SURAMAR**, the city of Suramar at dusk, a dark theme on a mid-dark violet rather than near-black. Pick SPRITE, NODE or SURAMAR per window from the terminal app's profile menu.

- **macOS** needs iTerm2 and Homebrew; `install.sh` installs the rest (Bash 5, Starship, bash-completion, the fonts).
- **Windows** needs Windows Terminal, Git for Windows, Python 3 and Developer Mode; `install.sh` adds Starship and Share Tech Mono. See [Set up a Windows PC](#set-up-a-windows-pc).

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
install.sh           set up a Mac (in Terminal) or a Windows PC (in Git Bash) from scratch; safe to re-run
sync.sh              status | pull | push [theme] for the terminal app's profiles (macOS: iTerm2;
                     Windows: Windows Terminal)
themes/<theme>/      one folder per theme, shared by every platform: palette.json (colors as hex),
                     starship.toml, design.md (why it looks this way), reference images
  sprite/            SPRITE (bash/bashrc loads its starship.toml in SPRITE windows)
  node/              NODE (bash/bashrc loads its starship.toml in NODE windows)
  phosphor/          PHOSPHOR, the default profile (bash/bashrc loads its starship.toml in PHOSPHOR windows;
                     ~/.config/starship.toml links to it for shells outside a theme's window)
  suramar/           SURAMAR (bash/bashrc loads its starship.toml in SURAMAR windows)
iterm2/              build.py (palette ↔ profile), sync.sh (iTerm2's part of ./sync.sh), and per theme
  <theme>/           profile.json (the iTerm2 profile) and .itermcolors presets
windows-terminal/    build.py (palette ↔ profile and color schemes), sync.sh (Windows Terminal's part of
                     ./sync.sh), fonts/ (Share Tech Mono for install.sh), load-font.ps1, and per theme
  <theme>/           profile.json (the Windows Terminal profile and its color schemes)
auto-swatches/       triggers.json (shared by every theme's iTerm2 profile) and hex_sgr.py (the script they call)
claude-code/         terminal.json, the Claude Code theme (~/.claude/themes/terminal.json links here)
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
| Keep a change I made in the terminal app's Settings window (a Settings edit) | `./sync.sh pull <theme>`, then commit |
| Change a color | edit `themes/<theme>/palette.json`, run `./sync.sh push <theme>`, then `python3 tools/contrast.py <theme>`; also run the other terminal app's build (`python3 windows-terminal/build.py build <theme>` on macOS, `python3 iterm2/build.py build <theme>` on Windows) before you commit; on the other platform, pull the commit and run `./sync.sh push <theme>` |
| Change the prompt | edit `themes/<theme>/starship.toml`; press Enter to see it |
| See the colors behind hex codes (On-demand swatches) | `hexswatch themes/sprite/palette.json`, or pipe any output: `cmd \| hexswatch` |
| See hex code colors without piping | Auto-swatches do it in iTerm2; see [Auto-swatches](#auto-swatches) |
| Switch light/dark | change the macOS appearance or the Windows mode; SPRITE follows (NODE, PHOSPHOR and SURAMAR show their single palette in both modes) |
| Open a SPRITE, NODE or SURAMAR window | iTerm2 › Profiles, or the new-tab menu (˅) in Windows Terminal › SPRITE Ver.2.21, NODE or SURAMAR (new windows open as PHOSPHOR, the default profile) |
| Check everything still works | `tests/run.sh` (GitHub Actions also runs it on macOS and Windows for each PR) |
| Set up a new Mac | clone or copy this folder to `~/.terminal`, run `./install.sh`, reboot |
| Set up a Windows PC | see [Set up a Windows PC](#set-up-a-windows-pc) |

Commit after each change; git history is the undo button.

## Set up a Windows PC

1. **Developer Mode:** Settings › System › For developers › Developer Mode on. `install.sh` makes native symbolic links and stops if it cannot; it never copies files in their place.
2. **Git for Windows** (with Git Bash) and Python 3, if missing: `winget install Git.Git` and `winget install Python.Python.3.13` in PowerShell.
3. **Open Git Bash.** Windows Terminal may have no Git Bash profile yet; start it from a PowerShell tab:
   ```powershell
   & "C:\Program Files\Git\bin\bash.exe" --login -i
   ```
4. **Clone and install** in that Git Bash:
   ```bash
   git clone https://github.com/eunai/terminal.git ~/.terminal   # private: Git Credential Manager asks you to sign in
   cd ~/.terminal && ./install.sh
   ```
   Install links `~/.bash_profile`, `~/.bashrc`, `~/.config/starship.toml` and the Claude Code theme into the repo, adds Starship with `winget` (Windows asks for administrator approval in a UAC prompt: accept it), adds Share Tech Mono for your user, pushes the three themes into Windows Terminal's `settings.json`, and once sets PHOSPHOR as the default profile and Windows Terminal's `theme` to `system`. If JetBrains Mono Nerd Font Mono is missing it prints the `winget` command for it. Safe to re-run.
5. **Restart Windows Terminal.** New windows open in PHOSPHOR; SPRITE, NODE and SURAMAR are in the new-tab menu. If text shows in a fallback font instead of Share Tech Mono, sign out of Windows and back in.
6. **Check:** `./sync.sh status` prints only `ok` lines; in Claude Code, pick the Claude Code theme once with `/theme`. Where Git Bash has no working `python3`, run the Python tools with `py -3` (`py -3 tools/contrast.py <theme>`).

Windows Terminal cannot match everything iTerm2 does (one font size for text and icons, no per-profile cursor blink, no auto-swatches, some palette colors with no slot); each theme's `design.md` lists its differences under "Windows".

## Auto-swatches

iTerm2 only: Windows has On-demand swatches (`hexswatch`) only. Eight iTerm2 triggers, `Auto-swatches 1` to `Auto-swatches 8`, give a swatch to up to eight hex codes per line, the last eight when a line has more. They work in shell output and in full-screen apps such as Claude Code; an app that redraws the screen may wipe a swatch, and On-demand swatches (`hexswatch`) stay the reliable route. The triggers live once, in `auto-swatches/triggers.json`, and every theme's `profile.json` gets a copy when you push.

- **Needs** iTerm2's Python runtime: Scripts › Manage › Install Python Runtime, then restart iTerm2. `install.sh` tells you if it is missing.
- **Turn off or on:** set `"disabled"` to `true` or `false` on all eight triggers in `auto-swatches/triggers.json`, then run `./sync.sh push <theme>` for every theme. They are on in this repo.
- **Check:** `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows three swatches in every theme's iTerm2 window.

## Conventions

- Terms for themes, palettes, the prompt and hex colors come from `GLOSSARY.md` (Light palette and Dimmed palette for SPRITE, NODE palette for NODE, PHOSPHOR palette for PHOSPHOR, SURAMAR palette for SURAMAR).
- Commit messages follow Conventional Commits (`docs(readme): …`) and carry no AI attribution; `githooks/commit-msg` rejects anything else.
- Bash scripts start with `#!/usr/bin/env bash`; `githooks/pre-commit` rejects other bash shebangs.
- `install.sh` turns the hooks on (`git config core.hooksPath githooks`); `./sync.sh status` reports whether they are on, and both accept an absolute path to this folder's `githooks/`, as Git worktree tools set it.
- Review also reads `CODING_STANDARDS.md` for the judgement calls no hook can check.

## Undo it all

- **Themes:** in iTerm2 Settings → Profiles, set your original profile as default. In Windows Terminal Settings → Startup, pick another default profile.
- **Prompt:** remove `eval "$(starship init bash)"` from `bash/bashrc`.
- **Shell:** on macOS, `chsh -s /bin/zsh`. Your old `.zshrc` and `.zprofile` are untouched.
- **Older backups** from before this folder existed: `~/.config/iterm2/*.pre-*`, `~/.config/starship.toml.*`, `~/.claude/backups/settings.json.pre-bash5`, `~/.codex/config.toml.pre-bash5`.

## Good to know

- Scripts starting with `#!/bin/bash` still get macOS's Bash 3.2, which is why the pre-commit hook asks for `#!/usr/bin/env bash`.
- iTerm2 rewrites a profile file when you edit it in Settings, and Windows Terminal stops saving Settings edits to a linked `settings.json`; that's why profiles are synced instead of linked. A push or pull on Windows rewrites `settings.json` without its comments.
- Fonts: Share Tech Mono for text, JetBrains Mono Nerd Font for icons. See `themes/sprite/design.md`.
