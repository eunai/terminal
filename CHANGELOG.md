# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Login shells put Homebrew's `rustup` and `~/.cargo/bin` on `PATH` when `rustup` is installed with Homebrew, so `cargo` and `rustc` work in a new window.

## [2.2.0] - 2026-11-13

### Changed

- The window theme (Settings › Appearance › General › Theme) is now **Minimal**: the title bar, tab bar and toolbelt take the terminal background of the active tab's theme, so SPRITE's chrome is light in both macOS modes. The reference settings copy the window theme with the other app settings, and `./sync.sh status` reports a change to it.
- SAKURA's cursor and tag are a deep blossom pink (`#FF8FA8`) instead of leaf green, so the cursor no longer looks like NODE's green one. The prompt mark after a success is the text's pink (`white`), and ANSI green and bright green move to a spring green (`#89A46F`, `#A1BD87`), further from NODE's green. Run `./sync.sh push sakura` to apply it.

## [2.1.0] - 2026-11-13

### Added

- **SAKURA**, cherry blossom at night: a dark theme with saturated blossom pink text on a plum near-black, a leaf-green blinking cursor and tag, and the failure line "The petals fall.". The first theme from a subject rather than a screen or a scene. Push it with `./sync.sh push sakura` and pick the SAKURA profile in iTerm2; NODE stays the default profile.

## [2.0.0] - 2026-11-13

### Added

- A manual setup guide, `docs/manual-setup.md`: how to copy one part by hand (a theme, the fonts, the shared settings, a prompt, the Bash startup files, the Claude Code theme, auto-swatches), and every step of setting up a Mac as the owner does, as commands or Settings window actions, each with its check.
- The reference settings, `iterm2/reference/`: a copy of the owner's parent profile and of a chosen set of iTerm2 app settings (margins, pane titles, a status bar for each pane, the proxy icon, dimming, the toolbelt), to read and apply by hand. `./sync.sh reference` refreshes the copy from the Mac; it only reads iTerm2's preferences. `./sync.sh status` reports whether the copy is current.
- A list of changed settings, `docs/changed-settings.md`: the iTerm2 settings the owner changed from the defaults, with each value and a reason.

### Changed

- **Breaking:** the default profile is NODE instead of PHOSPHOR, as on the owner's Mac. `~/.config/starship.toml`, the prompt a shell outside a theme's window gets, now links to NODE's prompt: `./sync.sh status` prints `BROKEN` for the old link until you run `ln -sfn ~/.terminal/themes/node/starship.toml ~/.config/starship.toml`. Choose the default profile in iTerm2's Settings window.
- The four themes share one font size, window, Option key and status bar: Share Tech Mono 14 with JetBrains Mono Nerd Font Mono 10 (the size four presses of Cmd+- reached from 18), no transparency and no blur, the left Option key sending Esc+, and a status bar with git and a fixed spacer, colored by auto-rainbow. Push each theme to see it.
- The SPRITE profile is named `SPRITE` instead of `SPRITE Ver.2.21`, with the same GUID, so windows, the default-profile setting and saved arrangements keep it. A shell whose profile still has the old name gets SPRITE's prompt.
- The tooling runs as one Python tool, `terminal-themes`, through `uv`, with its own pinned Python instead of the Command Line Tools' `python3`. `./sync.sh` (`status`, `pull`, `push` and `reference`), `tools/contrast.py` and `iterm2/build.py` keep their calls, output and exit statuses; without `uv` they name `brew install uv` and the manual setup guide and stop with exit status 2.

### Removed

- **Breaking:** the installer. `./install.sh` and `terminal-themes install` are gone, and no command of the repo writes iTerm2's preferences. Set up a Mac by hand with `docs/manual-setup.md`. `./sync.sh status` still checks the symlinks and the git hooks, and names the guide where it named the installer.
- **Breaking:** Windows support. The setup is for macOS with iTerm2 only; v1.0.1 is the last version with Windows support, so use that version on a Windows PC. On another platform `./sync.sh` prints that and stops, with exit status 2, and changes nothing. `./sync.sh` always acts on iTerm2, and the variable that chose the terminal app has no effect. A palette edit now needs one build and one push. The test suite runs as one macOS job.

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

[Unreleased]: https://github.com/eunai/terminal/compare/v2.2.0...HEAD
[2.2.0]: https://github.com/eunai/terminal/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/eunai/terminal/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/eunai/terminal/compare/v1.0.1...v2.0.0
[1.0.1]: https://github.com/eunai/terminal/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/eunai/terminal/releases/tag/v1.0.0
