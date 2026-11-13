# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- SPRITE and NODE show a status bar (SPRITE: username, working directory, git, the running job; NODE: git), as PHOSPHOR and SURAMAR already do.

### Changed

- The SPRITE profile is named `SPRITE` instead of `SPRITE Ver.2.21`, with the same GUID, so windows, the default-profile setting and saved arrangements keep it. A shell whose profile still has the old name gets SPRITE's prompt.
- The tooling runs as one Python tool, `terminal-themes`, through `uv`, with its own pinned Python instead of the Command Line Tools' `python3`. `install.sh` installs `uv` with Homebrew when it is missing, and stops with a message when Homebrew is missing; `./sync.sh` without `uv` names `./install.sh` and stops with exit status 2. `./install.sh`, `./sync.sh`, `tools/contrast.py` and `iterm2/build.py` keep their calls, output and exit statuses.

### Removed

- **Breaking:** Windows support. The setup is for macOS with iTerm2 only; v1.0.1 is the last version with Windows support, so use that version on a Windows PC. On another platform `install.sh` and `./sync.sh` print that and stop, with exit status 2, and change nothing. `./sync.sh` always acts on iTerm2, and the variable that chose the terminal app has no effect. A palette edit now needs one build and one push. The test suite runs as one macOS job.

## [1.0.1] - 2026-11-09

### Fixed

- iTerm2: every theme now inherits from the parent profile by its name, "Default", instead of the first Mac's GUID for it, so on any Mac the themes take the settings they leave unset from that Mac's own "Default" profile, with no warning about an unknown parent.

## [1.0.0] - 2026-11-08

First release.

### Added

- Four themes, each with a palette, a Starship prompt and a design note, shared by both platforms:
  - **SPRITE**, after Otacon's photo viewer in *Metal Gear Solid 2*, with a Light palette and a Dimmed palette that follow the platform's light or dark mode.
  - **NODE**, after the Name Entry screen in *Metal Gear Solid 2*.
  - **PHOSPHOR**, after 1980s amber CRTs and the *Fallout: New Vegas* Pip-Boy: amber on warm black, and the Default profile new windows open with.
  - **SURAMAR**, after the city of Suramar at dusk in *World of Warcraft: Legion*: a dark theme on the deep indigo of the Nighthold sky, mid-dark rather than near-black.
- iTerm2 profiles on macOS and Windows Terminal profiles and color schemes on Windows, built from each theme's `palette.json`, with `./sync.sh push`, `pull` and `status` to keep the repo and the terminal app's live profile in step, and iTerm2 `.itermcolors` presets.
- Starship prompts for every theme, loaded per window by `bash/bashrc` from the terminal app's profile.
- Bash 5 shell setup (`bash/bash_profile` and `bash/bashrc`) that behaves the same on macOS and in Git Bash on Windows.
- The Claude Code theme (`claude-code/terminal.json`), which takes its colors from the ANSI colors so each window shows its own theme's palette.
- `hexswatch`, which gives every hex code in its input a swatch, on both platforms.
- Auto-swatches for iTerm2: up to eight hex codes per line get a swatch in shell output and in full-screen apps such as Claude Code.
- `tools/contrast.py` and the WCAG contrast targets every theme meets.
- `install.sh` to set up a Mac or a Windows PC from scratch; safe to re-run.
- A test suite (`tests/run.sh`) that runs on temporary copies and never touches real profiles, with GitHub Actions running it on macOS and on Windows in Git Bash.
- Git hooks that check commit messages (Conventional Commits) and script shebangs.

[Unreleased]: https://github.com/eunai/terminal/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/eunai/terminal/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/eunai/terminal/releases/tag/v1.0.0
