# Tooling: which language for the installer, a theme preview during installation, and one installer for people and agents

Researched 2026-11-11 on this Mac (macOS 27.2, iTerm2 3.7.7, Terminal.app 2.15) against the repo at commit `a2b569a` and the current documentation and source of each tool. Versions below are the latest releases on 2026-11-11, read from each project's GitHub releases, PyPI, npm or crates.io: uv 0.13.7, Textual 8.2.8, Rich 15.0.0, Go 1.27.4, Rust 1.99.1, Bubble Tea v2.1.1, Lip Gloss v2.1.0, huh v2.0.3, gum v2.0.2, Ratatui 0.30.2, Ink 8.0.0, OpenTUI 0.8.4, `@clack/prompts` 1.9.0, Bun 1.4.4, Deno 2.9.8, pnpm 12.18.0.

**Scope.** macOS with iTerm2 is the target, because the owner plans to remove Windows Terminal from the repo first. Cross-platform cost or benefit appears only as a secondary point.

**How the claims were checked.**

- Repo facts come from reading the files.
- Facts about this Mac come from read-only commands: `sw_vers`, `/usr/bin/python3 --version`, `/bin/bash --version`, a `plistlib` read of `~/Library/Preferences/com.googlecode.iterm2.plist`, `xattr`, `codesign -dv`.
- Two throwaway prototypes ran in the session scratchpad, outside the repo and outside iTerm2's folders: a Textual theme picker and a Rich SVG card. §Q2 describes what they showed.
- Anything not backed by one of these is marked **unverified**.

Terms follow [GLOSSARY.md](../../../GLOSSARY.md): theme, palette, live profile, parent profile, baseline, capture, pending capture, Settings edit, panel, label, failure line, Auto-swatches, Claude Code theme.

## Question

1. Which implementation language and toolchain fits the repo and the planned commands (capture, approve, reset-and-install, restore, a generated settings reference)? The candidates: stay with Bash plus standard-library Python, Python with `uv`, TypeScript, Go or Rust.
2. Can Python with Textual preview the iTerm2 profiles during installation, and what is the most faithful preview possible?
3. How can one installer serve both a person at a terminal and a coding agent or CI job?
4. How should the installer model components, with iTerm2 as the default component and the rest optional?

## Recommendation

**Hybrid: a thin Bash bootstrap plus one Python tool run by `uv`.**

- `install.sh` stays the entry point a person types, and runs on macOS's `/bin/bash` 3.2. It checks for Homebrew, runs `brew install uv` and then hands over to `uv run <tool> install "$@"`.
- Everything else moves into one Python package in the repo with a `pyproject.toml` and a `uv.lock`: the sync decisions, the components, capture, approve, reset, restore and the settings reference.
- uv supplies a pinned, current Python, so the tool no longer depends on the Command Line Tools' Python 3.9.6, which reached end of life on 2025-10-31.
- Textual provides the optional terminal UI.
- `./sync.sh` and `./install.sh` remain as wrappers, so existing commands keep working, as `CODING_STANDARDS.md` requires.

**Why this one:**

- **About half the code is already Python.** It is the Theme module (`tools/theme.py`), `iterm2/build.py`, `tools/contrast.py` and `auto-swatches/hex_sgr.py`. `hex_sgr.py` must stay Python in any case: iTerm2 runs it on its own Python runtime.
- **The new commands are plist work.** Python's standard-library `plistlib` already reads this Mac's binary iTerm2 preferences in full, including its `bytes` and `datetime` values. `plutil -convert json` refuses the same file ("Invalid object in plist for JSON format", verified). Bash cannot do this work without one of those tools.
- **The tool cannot be separated from the repo.** The checkout at `~/.terminal` is the source of truth that every symlink points into. The usual advantage of Go or Rust, one binary to download, buys little when the person must clone the repo anyway.
- **The tests survive a rewrite unchanged.** They drive the repo's commands from outside, so the migration can go step by step behind the same command names.

**Second choice: Go**, with Bubble Tea v2, Lip Gloss v2 and huh. Take it if the owner wants one self-contained executable and to stop depending on Python for the tool.

- Go's linker signs binaries ad hoc by itself (verified with `codesign -dv`: `flags=0x20002(adhoc,linker-signed)`).
- Its TUI stack matches Textual, and `howett.net/plist` reads binary plists.
- It costs a rewrite of the colour maths and the Theme module. It still needs the clone, and Python stays for `hex_sgr.py` anyway.

**Not recommended:**

- **Staying as it is.** Capture, approve and restore in Bash would push more decisions into Bash that call out to Python. The repo already flags that split as debt: "`sync.sh` still keeps its own theme list until its sync decisions move to Python" (`CODING_STANDARDS.md`).
- **Rust.** It offers the same benefits as Go at a higher cost for one maintainer.
- **TypeScript.** No Node on a fresh Mac and no TypeScript in the repo. pnpm, Bun or Deno is one more runtime layer.

## Short answer

**1. Language.**

- Use the hybrid above. Python with uv fits the repo's work (JSON, plist, colour maths, file copies, `defaults`, `launchctl`) and reuses its code.
- The bootstrap needs only what a Mac set up for this repo already has: Homebrew, which installs the Command Line Tools, and with them `git`.
- Go is the second choice. Rust and TypeScript bring no advantage here.

**2. Textual preview: yes for colours and the prompt; no for fonts and window chrome.** A Textual app paints 24-bit colour, so a mock pane can show each theme exactly as hex:

- background and foreground
- the 16 ANSI colours, and the bold, link, selection and cursor colours
- the tab colour as a swatch
- the real Starship prompt with its panels, labels and failure line: `starship prompt` runs with the theme's `starship.toml`, and the pane maps ANSI 0–15 onto the palette

The prototype did this for all four themes (§Q2.3). What it cannot show:

- **Fonts.** The pane draws in the font and size of whatever terminal app runs the installer. Share Tech Mono and JetBrains Mono Nerd Font appear only if that app already uses them.
- **iTerm2's rendering:** blur, transparency, cursor blink, line spacing, and the window chrome (tab bar, title bar, the status bar as iTerm2 draws it).

The most faithful live preview, once the live profiles exist in iTerm2, is iTerm2's own `OSC 1337 ; SetProfile=<name>` on the installer's session: the session then shows the real profile, font included. Best combination:

- a Textual picker with a mock pane, which works in any terminal with 24-bit colour
- a "try it live" key that sends `SetProfile` when the installer runs in iTerm2
- SVG cards rendered with Rich in the theme's own font for the settings reference

**3. One installer for both.**

- **Plan, then apply.** `plan` shows what would change; `install` / `apply` changes it.
- **A flag for every prompt.** `--yes` / `--no-input`, `--dry-run`, `--json`, and `status --json` as the machine-readable status.
- **Prompts only on a TTY.** Prompt or open the TUI only when stdin and stdout are TTYs.
- **Documented exit codes.** Steps that need a person (sudo, quitting iTerm2, a macOS permission) end with a distinct exit code and the exact command to run, never a hang.
- **Instructions for agents.**
  - Put a short "Install or repair" section in `AGENTS.md`, which `CLAUDE.md` links to.
  - Put the full steps in an install document an agent can follow.
  - Optionally add a Claude Code skill with `disable-model-invocation: true`, so the skill runs only when the person asks.
- The sources are clig.dev, Mistral's Spaces CLI post (March 2026) and Anthropic's tool-writing guidance; see §Q3. `llms.txt` is a website convention and does not fit a private repo.
- Textual launched without a TTY did not fail: it wrote screen-control codes into the output file and kept running until it was killed (verified). The tool must check for a TTY itself.

**4. Components.**

- **Default:** `iterm2`, which covers the baseline, the four themes' live profiles, the default profile and the iTerm2 app settings.
- **Optional:** `fonts`, `bash-startup`, `bash5-login-shell`, `starship`, `launchd-path`, `claude-code-theme`, `auto-swatches`, `iterm2-shell-integration`, and `git-hooks` for maintainers.
- Each component declares its dependencies, whether it needs sudo, how it reports status, its plan and apply steps, and what it backs up and restores.
- **Choosing components:** select by flag (`--with`, `--without`, `--only`, `--all`) or in a TUI checklist.
- **Ambiguities for the owner:** "others" could mean other components or other terminal apps. It is also open whether `fonts` belongs in the default (the themes name Share Tech Mono) and whether the "full setup" installs Homebrew and iTerm2 themselves.

## Comparison

| | Bash + stdlib Python (today) | **Python + uv (recommended hybrid)** | Go (second choice) | Rust | TypeScript (Node + pnpm, or Bun, or Deno) |
|---|---|---|---|---|---|
| **Needs on a fresh Mac before the tool runs** | Command Line Tools (for `git` and `python3` 3.9.6, which is end of life) and Homebrew | Homebrew, then `brew install uv`; uv downloads its own Python (network) | Nothing to run a built binary. Building from source needs `brew install go`, and a private repo has no public binary to download | Same as Go (`rustup` or `brew install rust` to build) | Node ≥ 22 for Ink 8, or Bun ≥ 1.3.14 for OpenTUI; or a `bun build --compile` / `deno compile` binary |
| **Binary plist (iTerm2 preferences)** | `plistlib` (verified on this Mac); Bash only through `defaults`, `plutil` or PlistBuddy | `plistlib` (verified) | `howett.net/plist` (XML, binary, OpenStep) | `plist` crate 1.10.3 (binary and XML, serde) | `plist` 5.1.1 on npm (XML, binary, OpenStep) |
| **JSON, colour maths, existing code** | As now | Reuse `theme.py`, `contrast.py`, `build.py` as they are | Rewrite about 330 lines of Python (without Windows Terminal) | Rewrite | Rewrite |
| **TUI** | `gum` from shell scripts only | Textual 8.2.8 (24-bit colour, `run_test` pilot, SVG screenshots, inline mode) | Bubble Tea v2 + Lip Gloss v2 (colour downsampling) + huh forms | Ratatui 0.30.2 (`TestBackend`) | Ink 8 (React), OpenTUI 0.8.4 (Zig core, young), Clack (prompts only) |
| **Tests** | The Bash suite as now | Bash suite unchanged; add pytest-textual-snapshot for the TUI | Bash suite unchanged; `teatest` for the TUI (**unverified**) | Bash suite unchanged; `TestBackend` | Bash suite unchanged; `ink-testing-library` (**unverified**) |
| **Distribution** | `git clone` + `./install.sh` | The same; `uvx --from git+…` works for a tool but still needs the clone for the data | Release binaries need authentication on a private repo; a Homebrew tap needs git credentials | Same as Go | npm package or compiled binary; same private-repo limits |
| **Signing** | none needed | none needed (uv and its Python come from Homebrew or Astral) | ad-hoc signature added by the linker (verified); Developer ID and notarisation only to distribute to others | the linker signs ad hoc (**unverified** here) | `deno compile` signs ad hoc (documented) |
| **One maintainer with coding agents** | Two languages, logic split between them | One main language; agents know Python well | One language; strong typing | Slower builds; more ceremony | Package manager + runtime + build step |
| **Migration cost** | none | Low: wrap, then move logic step by step | Medium: full rewrite of the logic | High | Medium-high |
| **`hex_sgr.py`** | Python | Python | Still Python (iTerm2 runs it) | Still Python | Still Python |

## Findings

### Q1. Language and toolchain

#### 1.1 What the repo does today

| File | Language, lines | Reads | Writes or runs |
|---|---|---|---|
| `install.sh` | Bash, 190 | `brew list`, `/etc/shells`, `dscl`, `launchctl getenv PATH`, iTerm2's `uv/bin/uv` | `brew install` (formulae and casks); symlinks with a `.pre-terminal` backup; `git config core.hooksPath`; `curl` of iTerm2 shell integration; `sudo tee -a /etc/shells`; `chsh`; `sudo launchctl config user path`; `./sync.sh push` per theme; 4 × `defaults write com.googlecode.iterm2` |
| `sync.sh` + `iterm2/sync.sh` | Bash, 89 + 107 | live `DynamicProfiles/<theme>.json`, `.git/<theme>-last-sync.json`, `git show HEAD:` | copies profiles in and out of `DynamicProfiles/`; runs `iterm2/build.py` for every JSON comparison and conversion |
| `tools/theme.py`, `iterm2/build.py` | Python, 191 + 40 | `palette.json`, `profile.json`, `auto-swatches/triggers.json` | `profile.json`, `.itermcolors` presets (through `plistlib`) |
| `tools/contrast.py` | Python, 95 | live or repo profile, `starship.toml` | WCAG grades |
| `auto-swatches/hex_sgr.py` | Python, 18 | – | runs inside iTerm2's Python runtime |
| `windows-terminal/*` | Python 277 + Bash 116 + PowerShell 22 | – | to be removed |
| `bash/bashrc`, `bash/bash_profile`, `githooks/*` | Bash | – | stay Bash in any design: they are the shell's startup files and Git's hooks |
| `tests/*.test.sh` | Bash, 136 tests in 7 files | – | sandbox copy of the repo with a temporary `HOME`; 31 of the tests (`windows-terminal.test.sh`) go with Windows Terminal |

The pattern: Bash orchestrates and Python does every data operation, through `python3 -I` calls from `tools/python.sh`. The planned commands are almost all data work:

- **capture:** read the parent profile from `New Bookmarks` and chosen keys from the iTerm2 preferences plist
- **approve:** diff, then write the baseline
- **reset-and-install:** back up, then write the profiles and app settings
- **restore**
- **settings reference:** generate a document from the baseline

**The plist matters.** This Mac's `com.googlecode.iterm2.plist`:

- is binary (`bplist00`) with 146 top-level keys and 5 profiles;
- holds four `bytes` values (`Workgroups`, `CodeReviewSavedPrompts`, `StatusPriorityEntries`, `NSOSPLastRootDirectory`) and one `datetime` (`SULastCheckTime`);
- loads in full with `plistlib` (verified);
- makes `plutil -convert json -o /dev/null` fail with "Invalid object in plist for JSON format" (verified), so a "convert to JSON and use jq" route in Bash does not work on this file.

#### 1.2 What a fresh Mac has before the installer runs

- **Bash:** `/bin/bash` is 3.2.57 (verified). `install.sh` runs on it before Homebrew's Bash 5 exists, because `#!/usr/bin/env bash` finds `/bin/bash` first. The scripts use no Bash 4+ features today (checked with grep). Keep it that way for the bootstrap, and test it under `/bin/bash`.
- **Python:** `/usr/bin/python3` comes with the Command Line Tools and is 3.9.6 on this Mac (verified). Python 3.9 reached end of life on 2025-10-31, and 3.10 on 2026-10-01 ([Python devguide](https://devguide.python.org/versions/)).
- **Homebrew:** Homebrew's installer installs the Command Line Tools itself ("The Xcode Command Line Tools will be installed.", [`Homebrew/install` `install.sh`](https://github.com/Homebrew/install/blob/HEAD/install.sh) L783). It needs `bash` and supports `NONINTERACTIVE=1` for unattended runs ([Homebrew installation](https://docs.brew.sh/Installation)). The README already lists Homebrew and iTerm2 as prerequisites, so `git` and `python3` exist by the time the repo is cloned.
- **uv:** uv ships as a standalone binary. Install it with `brew install uv` ("in the core Homebrew packages") or `curl -LsSf https://astral.sh/uv/install.sh | sh`. A version-pinned form exists (`https://astral.sh/uv/0.13.7/install.sh`), and `UV_NO_MODIFY_PATH=1` stops the installer from editing shell profiles ([uv installation](https://docs.astral.sh/uv/getting-started/installation/)).
- **uv's Python:** "`uv run` will search for and use the required Python version … The Python version will download if it is not installed" ([uv scripts guide](https://docs.astral.sh/uv/guides/scripts/)). The first run therefore needs network access, and so does Homebrew.

So the bootstrap order would be: Homebrew (already a prerequisite) → `brew install uv` inside `install.sh` → `uv run`. That is one more Homebrew formula and no new manual step.

#### 1.3 Python with uv: how the tool would be laid out

- **A project, not loose scripts.** Put one `pyproject.toml` and `uv.lock` at the repo root and the package in a folder such as `tools/`, with a console entry point. `uv run <tool> …` runs it from the checkout.
- **Why not single-file scripts.** uv also runs single-file scripts with inline metadata (PEP 723): `uv add --script`, the shebang `#!/usr/bin/env -S uv run --script`, `uv lock --script` for a `<script>.lock`, and `exclude-newer` for reproducibility ([uv scripts guide](https://docs.astral.sh/uv/guides/scripts/)). Those suit one-off tools. A multi-command tool that shares the Theme module is cleaner as one project, and the prototypes in §Q2 used the script form only because they were throwaway.
- **Tools from git.** `uvx --from git+https://…@<tag>` and `uv tool install git+https://…` install a tool from a git URL ([uv tools guide](https://docs.astral.sh/uv/guides/tools/)). For this repo that would separate the tool from the data it acts on, and the symlinks must point into the clone. Keep it as a later option.
- **No dependencies for the core.** Keep the core on the standard library, as today, with Textual as the only dependency, in an optional dependency group for the TUI. A CI job or an agent can then run `status`, `plan` and `install --yes` without downloading Textual. **Unverified:** how much time and download that saves; Textual and Rich are pure Python wheels.
- **CI:** the macOS job adds uv (`brew install uv`, or Astral's `setup-uv` action, **unverified** by name and version here) and keeps `bash tests/run.sh`.

#### 1.4 The test suite

`CODING_STANDARDS.md` already requires the property that makes the rewrite cheap: "Tests run the repo's own commands … and assert what they print or write. A test that imports a tool's functions … does not belong in the suite."

- **The suite survives.** It survives any implementation language as long as the command names and outputs stay. The `ok` / `DIFFERS` / `MISSING` lines of `./sync.sh status` are the contract.
- **New tests.** New commands get tests of the same kind, in Bash or in pytest calling `subprocess`; the latter is still "from outside".
- **TUI tests.** Use Textual's `run_test` pilot, which runs "headlessly … returns a `Pilot`" with `press`, `click`, `pause` and a `size` argument. Add `pytest-textual-snapshot`, which compares SVG screenshots against a saved baseline, with `--snapshot-update` to accept a change ([Textual testing guide](https://textual.textualize.io/guide/testing/)).
- **Windows.** The Windows CI shards and `windows-terminal.test.sh` go with Windows Terminal.

#### 1.5 Go, Rust and TypeScript on the same questions

- **Go.**
  - **Signing:** the darwin/arm64 linker signs ad hoc. A local `go build` (go1.27.3) gave `Signature=adhoc`, `flags=0x20002(adhoc,linker-signed)`.
  - **Gatekeeper:** a downloaded binary is checked only when it carries `com.apple.quarantine`. `curl` set only `com.apple.provenance`, not `com.apple.quarantine`, on a downloaded file (verified with `xattr -l`). Files from a browser get the quarantine flag. That is the case that needs a Developer ID signature and notarisation, which Apple requires for software "distributed with Developer ID" ([Apple: Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)).
  - **Distribution:** none of this is needed for `go build` from the clone. A Homebrew tap is a git repo (`brew tap user/repo`; `brew install user/repo/formula`, with `brew trust` for third-party taps) ([Homebrew: How to Create and Maintain a Tap](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap)). Private taps and private release assets need credentials, which docs.brew.sh points to without detailing (**unverified** beyond that page).
- **Rust.** It has the same distribution profile as Go: the `plist` crate reads binary plists ([docs.rs/plist](https://docs.rs/plist/latest/plist/)), and Ratatui has a `TestBackend` that "renders to an [in-]memory buffer" ([docs.rs](https://docs.rs/ratatui/latest/ratatui/backend/struct.TestBackend.html)). Nothing in this repo needs Rust's guarantees, and compile times and the learning curve cost one maintainer more than Go's.
- **TypeScript.**
  - **Plist:** npm's `plist` 5.1.1 parses binary plists ("Supports XML, binary (bplist00), and OpenStep formats", npm readme).
  - **Single binaries:** `bun build --compile --target=bun-darwin-arm64` ([Bun docs source](https://github.com/oven-sh/bun/blob/main/docs/compiler/executables.mdx)) and `deno compile` produce one binary, and Deno's signs ad hoc ("equivalent to `codesign -s -`", [Deno compile](https://docs.deno.com/runtime/reference/cli/compile/)).
  - **Runtime:** Ink 8 needs Node ≥ 22 (npm `engines`). OpenTUI's core needs Bun ≥ 1.3.14 or Node ≥ 26.4, is written in Zig, and is at 0.8.x.
  - **Package manager:** pnpm adds a layer the repo has none of today.

### Q2. A Textual preview of the themes

#### 2.1 What Textual and Rich render

- **24-bit colour.** Textual writes 24-bit SGR codes. Rich, which Textual uses for output, picks the colour depth from the environment: `COLORTERM` of `truecolor` or `24bit` gives truecolor; otherwise the `TERM` suffix decides, and the default is 16 standard colours ([Rich `console.py` `_detect_color_system`](https://github.com/Textualize/rich/blob/v15.0.0/rich/console.py#L789-L812)). Textual's `TEXTUAL_COLOR_SYSTEM` (default `auto`) overrides this (`textual/constants.py` L149).
- **ANSI colours versus hex.** By default Textual turns ANSI colour names into RGB from its own built-in theme: the `ANSIToTruecolor` filter with `MONOKAI` for dark and `ALABASTER` for light ([`textual/filter.py` L219](https://github.com/Textualize/textual/blob/v8.2.8/src/textual/filter.py#L219), `app.py` L563-L616). The FAQ says Textual "will not generate escape sequences for the 16 themeable ANSI colors" unless `App.ansi_color = True` (since 0.80.0) ([Textual FAQ](https://textual.textualize.io/FAQ/)). For a preview this means:
  - **To show a theme anywhere,** paint every colour as the theme's hex. A widget styled "red" would show Monokai's red, not the theme's.
  - **To show the colours of the terminal the preview runs in,** set `ansi_color=True` and paint ANSI names. This is the live-profile route in §2.4.
- **Terminal.app.** The Textual FAQ still says Terminal.app "is limited to 256 colors" and recommends iTerm2, Kitty or WezTerm. Terminal.app 2.15 on this Mac contains the strings `COLORTERM` and `truecolor` in its binary, which suggests it advertises 24-bit colour on macOS 26 and later (**unverified**: not run). Apple announced 24-bit colour for Terminal in macOS Tahoe at WWDC 2025 (reported by [MacRumors](https://www.macrumors.com/2025/06/16/apples-terminal-app-macos-tahoe/), secondary source). Where colour is reduced, Rich downgrades hex to the nearest of 256 colours, and the preview is then approximate.
- **Fonts.** A TUI cannot set the font, its size, line height or ligatures. Glyphs draw in the font of the terminal running the installer. The Textual FAQ discusses fonts only as settings to change in the terminal app.
- **Cursor.** Textual can draw a block in the cursor colour. It does not change the terminal's own cursor shape or blink for a preview. iTerm2's `OSC 1337 ; CursorShape=N` would change the real cursor, see §2.4.
- **Raw escape codes.** Textual itself writes raw OSC sequences through its driver, for example OSC 52 in `copy_to_clipboard` (`app.py` L1786). An app can therefore emit iTerm2's `OSC 1337` codes, though `_driver` is private. `App.suspend()` hands the terminal back temporarily as a public alternative (**unverified** in iTerm2).
- **Running without a TTY.** With stdin from `/dev/null` and stdout to a file, the prototype did not stop. It wrote the alternate-screen and mouse-mode codes (`ESC[?1049h ESC[?1000h …`) into the file and kept running until it was killed (verified). The installer must decide on its own whether the TUI may start.

#### 2.2 What a preview can and cannot show

| Can show exactly (as hex, 24-bit) | Cannot show |
|---|---|
| Background, foreground, bold, link colours | The font: Share Tech Mono 18, the JetBrains Mono Nerd Font Mono non-ASCII font, sizes, line spacing |
| ANSI 0–15, with dim text (ANSI 8) and its contrast grade | Nerd Font icons, unless the installer's terminal font has them (the prototype's SVG showed boxes in their place) |
| Selection colour with selected text; cursor colour as a block; cursor text colour | Cursor shape and blink as iTerm2 draws them |
| The tab colour as a swatch | iTerm2's chrome: title bar, tab bar, toolbelt, the status bar as iTerm2 draws it |
| The real Starship prompt: panels, labels, failure line, from `starship prompt` with the theme's config | Blur, transparency, margins, "Use Bright Bold", minimum-contrast settings |
| SPRITE's Light and Dimmed palettes side by side | The automatic light/dark switch by macOS appearance |
| `contrast.py` grades next to each colour | Auto-swatches in action (they are iTerm2 triggers), except as an imitation |
| A diff of a pending capture against the baseline, key by key | |

#### 2.3 The prototype

`preview.py` (PEP 723 script, `textual==8.2.8`, run by `uv run --script`) did three things:

- listed `themes/*/palette.json` in an `OptionList` beside a mock pane;
- painted the pane in each theme's hex: the prompt, `ls` output in ANSI 4 and ANSI 2, a diff in ANSI 1 and ANSI 2, a dim comment in ANSI 8, selected text, the failure line after `--status 1`, a cursor block, the 16 ANSI swatches and the tab colour;
- built the prompt from the real `starship prompt --terminal-width 78` output, with its ANSI codes parsed by `Text.from_ansi` and colours 0–15 replaced by the palette.

It ran headless through `run_test(size=(110, 30))`, with the pilot pressing `down` to move through the themes and `save_screenshot` writing SVGs. With uv's cache warm the whole run took 1.3 s. What the screenshots showed:

- **All four themes rendered with the right colours.** SPRITE (Light palette, background `#C9CFC2`) showed its fixed-hex panels (sidebar tag, sage directory panel, olive git panel). SURAMAR showed its fel-green tag panel, its `dir …` · `branch …` labels and "The Nightwell falters [1]" in ANSI 1.
- **Fonts belong to the renderer.** The SVG used Rich's default font, Fira Code, and the Nerd Font prompt symbols came out as empty boxes. This is the font limit in §2.2, made visible.
- **Starship reads `$PWD`, not the working directory of the process.** The first run showed the scratchpad path until `PWD` was set as well.
- **The picker is not themed.** It kept Textual's default blue. A real installer could build a Textual `Theme` from the palette for its own widgets.

A second throwaway, `svgcard.py` (Rich 15.0.0 only, no Textual), built a Rich `TerminalTheme` from each `palette.json` (background, foreground and ANSI 0–15). It printed the real prompt output and called `Console.export_svg(theme=…, code_format=…)`, with the template's `Fira Code` replaced by `Share Tech Mono`. QuickLook then rendered the PHOSPHOR card in Share Tech Mono, amber on warm black, with the PHOSPHOR tag panel and "!!! WARNING: LOCKOUT IMMINENT !!! [1]". That font appears only because it is installed on this Mac.

The approach is a static image with the theme's own font, suited to the generated settings reference. Rich's `export_svg` and `export_html` take that `theme` and template ([Rich `console.py`](https://github.com/Textualize/rich/blob/v15.0.0/rich/console.py) L2244, L2352).

#### 2.4 Previews that show the real thing (outside a TUI)

- **`OSC 1337 ; SetProfile=<name> ST`** changes "the session's profile on the fly" ([iTerm2 escape codes](https://iterm2.com/documentation-escape-codes.html)).
  - **What it shows:** run in the installer's own iTerm2 session, it shows the real profile: font, colours, cursor and blur.
  - **Conditions:** the live profiles must already be in `DynamicProfiles/`, and the installer must run in iTerm2.
  - **Restoring:** switch back to the starting profile at exit (from `$ITERM_PROFILE`).
  - **Unverified:** whether the change stays with the session only (the documentation does not say), and how Textual behaves when the font changes under it (the cell size changes, which should arrive as a resize).
- **`OSC 1337 ; SetColors=<key>=<RRGGBB>`** changes "the current session's colors". It takes keys `fg bg bold link selbg selfg curbg curfg underline tab` and the ANSI names `black` … `br_white`, or `preset=<name>` for an imported colour preset. It can show a palette before the profiles are installed, but not the font. `OSC 1337 ; CursorShape=N` sets block, bar or underline. No escape code changes the font or font size (same page).
- **AppleScript** `create window with profile "<name>"` (or `create tab with profile`) opens a real window per theme ([iTerm2 scripting](https://iterm2.com/documentation-scripting.html); the page lists AppleScript as deprecated). macOS asks once for permission to control iTerm2 (**unverified** wording).
- **iTerm2 Python API** `Window.async_create(connection, profile=…, command=…)` opens a window with a profile ([Window docs](https://iterm2.com/python-api/window.html)). It needs "Enable Python API" in Settings › General › Magic ([iTerm2 General settings](https://iterm2.com/documentation-preferences-general.html); on here: `EnableAPIServer = 1`). Since 3.3.9, scripts started from the command line prompt for permission, avoided with `it2run` ([Running a script](https://iterm2.com/python-api/tutorial/running.html)). The `iterm2` package is 2.30 on PyPI. This is heavier than AppleScript for the same result.
- **Image or HTML:** the Rich `TerminalTheme` + `export_svg` / `export_html` route in §2.3. It is faithful in colour and font (when installed or embedded) and works anywhere, including in Terminal.app via `qlmanage -p`, but it is static.

**Best faithful design:**

- the Textual picker with the hex mock pane, which works in Terminal.app and in iTerm2;
- in iTerm2, after the `iterm2` component is applied, a key that sends `SetProfile` for the highlighted theme to the installer's own session and switches back on exit;
- the SVG cards for the settings reference.

#### 2.5 The same preview in other toolchains

- **Bubble Tea v2 + Lip Gloss v2 (Go).** This is the closest equivalent. Lip Gloss supports truecolour, "automatically downsampling colors to the best available" profile, and Bubble Tea has "built-in color downsampling" (READMEs). huh v2 gives forms and checklists. Effort for the mock pane would be the same.
- **Ratatui (Rust).** `Color::Rgb`, layouts and `TestBackend` cover the same pane, with more code per widget.
- **Ink (React for CLIs), OpenTUI, Clack.** Ink can draw the pane in hex. OpenTUI can too, but is young. Clack has only prompts ("stylish interactive prompts"): no side pane that updates as the selection moves.
- **`gum` v2.** Its domain is "glamorous shell scripts": `gum choose`, `gum confirm` and `gum style` with colours. A Bash installer could show a static styled block per theme. A pane that redraws while you move through a list is outside what it is for.
- **Plain Rich + `questionary`.** Rich can print each theme's static card in the terminal (the same code as §2.3). `questionary` 2.1.1 selects from a list, but the card cannot follow the highlight. This is enough for a "show all four, then pick" flow, with no Textual dependency.

### Q3. One installer for a person and for an agent

#### 3.1 Published guidance

**[clig.dev](https://clig.dev/)** (Command Line Interface Guidelines):

- "Only use prompts or interactive elements if `stdin` is an interactive terminal (a TTY)"; "If `stdin` is not an interactive terminal, skip prompting and just require those flags/args".
- "If `--no-input` is passed, don't prompt or do anything interactive".
- "Display output as formatted JSON if `--json` is passed".
- `-n`/`--dry-run`: "Do not run the command, but describe the changes that would occur".
- "Confirm before doing anything dangerous … prompt … if running interactively, or requiring them to pass `-f` or `--force` otherwise".
- "Return zero exit code on success, non-zero on failure".
- Primary output to stdout, messages and errors to stderr.
- "operations should be idempotent where possible"; "Make it recoverable".
- "Humans come first, machines second" while still offering "machine-readable output where it does not impact usability".
- `NO_COLOR` and no colour when not a TTY.

**[Mistral, "Spaces: A CLI Built for Humans and Agents"](https://mistral.ai/news/spaces)** (2026-03-31):

- "Every interactive input has a flag equivalent".
- `-y` is "a contract that says: I'm providing everything you need programmatically, don't block on stdin", and when a prompt cannot be resolved "it fails loudly instead of hanging".
- "Every flag has a smart default for headless mode".
- "An agent queries the registry and gets JSON back. Same data, different rendering".
- Their TUI picker had locked an agent out: "It was locked out of the command entirely". The agent "started by running `--help` across the relevant commands".

**[Anthropic, "Writing effective tools for agents"](https://www.anthropic.com/engineering/writing-tools-for-agents)** (2025-09-11), written for model tools but applicable to a CLI an agent runs:

- "return only high signal information back to agents";
- errors that "clearly communicate specific and actionable improvements";
- a concise or detailed response option;
- pagination, filtering and truncation to save tokens.

**Instruction files:**

- **[AGENTS.md](https://agents.md/)** is "a README for agents" holding setup and test commands; "the closest one takes precedence". The repo already has `AGENTS.md`, with `CLAUDE.md` linked to it.
- **[llms.txt](https://llmstxt.org/)** is "a proposal to standardise on using an `/llms.txt` file to provide information to help agents use a website". It is for websites, not installation, so it does not fit a private repo.
- **Cline's `llms-install.md`** is a free-form install guide for its MCP marketplace, and its marketplace calls it optional ([Cline blog](https://cline.bot/blog/introducing-the-mcp-marketplace-clines-new-app-store)). It is a convention with no specification.
- **Claude Code project skills** live in `.claude/skills/<name>/SKILL.md`. `disable-model-invocation: true` keeps Claude from loading one by itself, so it runs only on `/name` ([Claude Code skills](https://code.claude.com/docs/en/skills)).

**Observed in this session** (Claude Code's Bash tool, running inside iTerm2):

- `test -t 0` and `test -t 1` both fail: no TTY.
- `CLAUDECODE=1` is set.
- `TERM=xterm-256color`, `COLORTERM=truecolor` and `TERM_PROGRAM=iTerm.app` are inherited from iTerm2.

So check `isatty()` on stdin and stdout, never the `TERM*` variables: those would wrongly report an interactive iTerm2 session to an agent.

#### 3.2 Proposed command contract

Names are placeholders: `<tool>` is the Python tool, and `./install.sh` passes its arguments through.

```text
<tool> status  [--json]                      # today's ./sync.sh status, for every component; exit 0 all ok, 3 something differs
<tool> plan    [COMPONENTS] [--json]         # what install would change; writes nothing
<tool> install [COMPONENTS] [--yes|--no-input] [--dry-run] [--json] [--allow-sudo]
<tool> capture | approve | reset | restore [BACKUP] [--component C] ... (same flags)
<tool> preview [THEME]                       # TUI or SVG; refuses without a TTY unless --svg DIR
<tool> sync status|pull|push [THEME]         # ./sync.sh calls this
```

- **Mode.**
  - **Interactive** only when stdin and stdout are TTYs, and neither `--yes` nor `--no-input` nor `CI` is set. Without arguments, interactive mode opens the TUI checklist; with Textual missing, it falls back to plain prompts.
  - **Otherwise** every choice comes from flags or a documented default: `iterm2` only, as the owner asked. A missing required answer exits 2 with the flag to pass.
- **Plan, then apply.** `plan --json` lists actions, each with:
  - its component;
  - its kind: `link`, `copy`, `defaults-write`, `brew`, `sudo`, `chsh`;
  - its target and its state before and after;
  - `needs_sudo`;
  - `reversible`;
  - `backup`.

  `install` computes the same plan and applies it. With `--dry-run` it prints the plan instead. A person sees the plan in the TUI before confirming; an agent shows `plan` output to the person, then runs `install --yes`.
- **Idempotent.** Each action checks first, as `install.sh` already does ("Safe to re-run: each step checks first"). A second `install` reports nothing to do and exits 0.
- **Exit codes** (proposal):
  - 0: success, or nothing to do;
  - 1: a step failed;
  - 2: usage error, or a missing answer in non-interactive mode;
  - 3: `status` found differences;
  - 4: a step needs a person (a sudo password, quitting iTerm2, a macOS permission, iTerm2's Python runtime). With exit 4 the JSON names the step and the exact command to run, and the tool never waits on a prompt it cannot show.

  An agent such as Claude Code cannot type a sudo password, so the sudo steps (`/etc/shells`, `launchctl config user path`) should, without `--allow-sudo`, report the command for the person rather than call `sudo`.
- **Output.** Results go to stdout: human lines by default, one JSON document with `--json`. Progress and errors go to stderr. No colour when not a TTY or when `NO_COLOR` is set. The `status --json` shape mirrors today's lines: `{"component": "iterm2", "item": "live sprite.json", "state": "differs", "fix": "<tool> sync pull sprite"}`.
- **Help.** `--help` on every command, with examples, since agents start there (Mistral).

#### 3.3 Where the agent instructions live

- **`AGENTS.md`:** a short "Install or repair this setup" section, a pointer plus the four commands (`status --json`, `plan --json`, `install --yes …`, `status`). Rules stay in `AGENTS.md`, so Claude Code and other agents read them.
- **An install document an agent can follow end to end,** for example `docs/install.md`:
  - prerequisites;
  - the bootstrap;
  - which components to offer the person;
  - which steps need the person (sudo, iTerm2 restart, Python runtime);
  - how to verify;
  - how to restore.

  A person can follow the same document, and the README links to it.
- **Optional: a Claude Code skill,** `.claude/skills/install/SKILL.md` with `disable-model-invocation: true`, so the person starts it with `/install` and it never runs by itself. It names the same steps.
- **No `llms.txt`** (§3.1).

### Q4. Component model

#### 4.1 Components drawn from today's `install.sh`

| Component | Default | What it does (today's step) | Needs | Backs up before changing | Depends on |
|---|---|---|---|---|---|
| `iterm2` | **yes** | Pushes the four themes' live profiles; writes the baseline (parent profile and chosen app settings, after the capture work lands); writes `Default Bookmark Guid` (default profile PHOSPHOR), `TabStyleWithAutomaticOption`, `TerminalMargin`, `TerminalVMargin` | iTerm2 installed; may need iTerm2 quit to write its preferences (**unverified**) | `defaults export com.googlecode.iterm2` (full copy); every existing `DynamicProfiles/<theme>.json` | – |
| `fonts` | open question | `brew install --cask font-share-tech-mono font-jetbrains-mono-nerd-font` | Homebrew | none (fonts are added, not replaced); restore uninstalls only what the tool installed | – (recommended by `iterm2`: the profiles name these fonts) |
| `bash-startup` | no | Links `~/.bash_profile` and `~/.bashrc`; `brew install bash-completion@2` | Homebrew | the replaced files (today: `*.pre-terminal`) | – |
| `bash5-login-shell` | no | `brew install bash`; add to `/etc/shells`; `chsh` | **sudo** | the previous login shell (`dscl . -read ~ UserShell`); a copy of `/etc/shells` | `bash-startup` |
| `starship` | no | `brew install starship`; link `~/.config/starship.toml` to PHOSPHOR's | Homebrew | the replaced file | `bash-startup` (`bash/bashrc` picks each theme's config) |
| `launchd-path` | no | `launchctl config user path …` | **sudo**; reboot | the previous `launchctl getenv PATH` | – |
| `claude-code-theme` | no | Links `~/.claude/themes/terminal.json` | – | the replaced file | – |
| `auto-swatches` | no | Links `hex_sgr.py` into `Scripts/AutoLaunch/`; turns the triggers on | iTerm2's Python runtime (`…/iTerm2/uv/bin/uv`), installed by the person | the replaced link; `triggers.json` state | `iterm2` |
| `iterm2-shell-integration` | no | `curl` iTerm2's `shell_integration/bash` | network | the replaced file | `bash-startup` |
| `git-hooks` | no (maintainer) | `git config core.hooksPath githooks` | – | the previous value | – |

- **Selection by flag:**
  - `--with starship,claude-code-theme` adds to the default;
  - `--only iterm2` and `--without fonts`;
  - `--all`;
  - an unknown name exits 2 and lists the names.
- **Dependencies:** a dependency is added automatically and the plan says so ("`starship` needs `bash-startup`: added").
- **In the TUI:** a checklist (Textual `SelectionList`) with the defaults ticked, dependencies ticked and greyed out, and the plan for the highlighted component in a side pane.
- **Backup and restore:**
  - **Where:** every apply writes to a dated folder outside `DynamicProfiles/` (the repo rule), for example `~/.local/state/<tool>/backups/<YYYYMMDD_HHMMSS>/`.
  - **Manifest:** `manifest.json` lists per component what was replaced and how to put it back: file copies, link targets, previous `defaults` exports, previous shell and PATH values.
  - **Restoring:** `restore [BACKUP] [--component C]` reverses one component or all of them, newest backup first by default. Restoring a component that needs sudo follows the same exit-4 rule.
- **iTerm2's preferences.** Writing them while iTerm2 runs may be overwritten when iTerm2 quits. The reset-and-install command needs its own check for this (`defaults` goes through `cfprefsd`; iTerm2's in-memory copy is **unverified**). The previous research note found the same caveat: "iTerm2 flushes on its own schedule".

#### 4.2 Ambiguities in the owner's wording

- **"iTerm2 only as default and others as optional"** reads two ways:
  - *others* = the other components (shell, prompt, fonts, Claude Code theme), the reading used above;
  - *others* = other terminal apps (Terminal.app, Ghostty, WezTerm, or Windows Terminal kept as optional) after all.

  The second would change the component model into one component per terminal app, with a palette-to-app build step for each.
- **"The full setup":** does it include installing Homebrew and iTerm2 themselves (`brew install --cask iterm2`), or keep them as prerequisites as the README does today?
- **"Installing this normally":** `git clone` + `./install.sh`, as today, or a one-line command? The repo is private, so `curl … | sh` from GitHub needs authentication, and so do release binaries.
- **"A preview … during installation":** the mock pane in any terminal, the live `SetProfile` preview in iTerm2, or both?

## Migration sketch (for the coordinator, not a plan)

1. **After Windows Terminal is removed:** add `pyproject.toml` and `uv.lock`, and make `tools/` a package with one entry point.
   - `./sync.sh` becomes `exec uv run <tool> sync "$@"`.
   - The sync decisions move from `iterm2/sync.sh` into Python.
   - The Bash suite stays unchanged and must pass.
   - CI's macOS job installs uv.
2. **Port the components:** move `install.sh`'s steps into the component model with `plan`, `install`, `status`, backups and `restore`. `install.sh` becomes the bootstrap: check Homebrew, `brew install uv`, `exec uv run <tool> install "$@"`. Test the bootstrap under `/bin/bash` 3.2.
3. **Add the new commands:** capture, pending capture, approve (baseline), reset-and-install and the generated settings reference, with the SVG cards.
4. **Add the Textual TUI** (component checklist, theme preview, capture diff) with snapshot tests. The TUI is an optional dependency group, and agents never need it.

## Open questions for the owner

1. "Others" in "iTerm2 only as default and others as optional": other components, or other terminal apps?
2. Is `fonts` part of the default component? The themes look wrong without Share Tech Mono.
3. Does the full setup install Homebrew and iTerm2, or keep them as prerequisites?
4. Is a Python dependency downloaded at install time (Textual from PyPI, a Python build from uv) acceptable, or must the core run with nothing beyond Homebrew packages? The recommendation keeps the core standard-library-only so that `--yes` runs need no PyPI.
5. Should the TUI open by default when there is a TTY and no arguments, or only on `install --tui` / `preview`?
6. In agent mode, should sudo steps be skipped and reported (proposed), or allowed with `--allow-sudo` in sessions where the person is present to type the password?
7. Is a one-binary Go tool worth a rewrite to the owner, for example to run the installer on a Mac with no Python and no uv? If yes, Go is the second choice.

## Unverified points

- Terminal.app 2.15 sets `COLORTERM=truecolor`: inferred from strings in its binary, not run.
- `SetProfile` scope (session only or not), and Textual's behaviour when a `SetProfile` changes the font under it.
- Whether writing `com.googlecode.iterm2` while iTerm2 runs survives iTerm2 quitting.
- The size and time saved by keeping Textual out of the non-interactive path.
- The Rust linker's ad-hoc signing, Bubble Tea's `teatest` and `ink-testing-library` (not checked against their sources).
- The private Homebrew tap and private release asset flow beyond docs.brew.sh's tap page.
- macOS's wording for the AppleScript automation permission.
- `CLAUDECODE=1` comes from observing this one session, not from Claude Code documentation.

## Sources

- **This repo:** `install.sh`, `sync.sh`, `iterm2/sync.sh`, `iterm2/build.py`, `tools/theme.py`, `tools/contrast.py`, `tools/python.sh`, `tests/run.sh`, `tests/lib.sh`, `tests/*.test.sh`, `.github/workflows/test.yml`, `CODING_STANDARDS.md`, `README.md`, `GLOSSARY.md`, `bash/bashrc`, `themes/*/palette.json`, `themes/*/starship.toml`; [the previous note on parent-profile inheritance](../20261111_0916-default-profile-inheritance-and-font-size/README.md).
- **This Mac, read only:** `sw_vers`; `/usr/bin/python3 --version` (3.9.6); `/bin/bash --version` (3.2.57); `xcode-select -p`; `plistlib` and `plutil -convert json` on `~/Library/Preferences/com.googlecode.iterm2.plist`; `defaults read com.googlecode.iterm2 EnableAPIServer`; `strings` on `/System/Applications/Utilities/Terminal.app/Contents/MacOS/Terminal`; `xattr -l` on a `curl` download; `codesign -dv` on a `go build` output; `test -t 0`, `test -t 1` and the environment in Claude Code's Bash tool.
- **uv:** [Installation](https://docs.astral.sh/uv/getting-started/installation/), [Running scripts](https://docs.astral.sh/uv/guides/scripts/), [Using tools](https://docs.astral.sh/uv/guides/tools/).
- **Python:** [Status of Python versions](https://devguide.python.org/versions/).
- **Homebrew:** [Installation](https://docs.brew.sh/Installation), [`Homebrew/install` `install.sh`](https://github.com/Homebrew/install/blob/HEAD/install.sh), [How to Create and Maintain a Tap](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap).
- **Textual 8.2.8:** [FAQ](https://textual.textualize.io/FAQ/), [Testing guide](https://textual.textualize.io/guide/testing/); source `src/textual/app.py` (L563-L616 `ansi_color` and `ansi_theme`, L1786 OSC 52, L1855-L1918 screenshots, L2133 `run_test`, L2311 `run(inline=…)`, L4718 `suspend`), `src/textual/filter.py` L219 `ANSIToTruecolor`, `src/textual/constants.py` L149, read from the installed wheel ([repository](https://github.com/Textualize/textual/tree/v8.2.8)).
- **Rich 15.0.0:** source `rich/console.py` (L789 `_detect_color_system`, L2244 `export_html`, L2352 `export_svg`), `rich/_export_format.py` (Fira Code), read from the installed wheel ([repository](https://github.com/Textualize/rich/tree/v15.0.0)).
- **iTerm2:** [Proprietary escape codes](https://iterm2.com/documentation-escape-codes.html), [Scripting (AppleScript)](https://iterm2.com/documentation-scripting.html), [Python API: Window](https://iterm2.com/python-api/window.html), [Python API: Running a script](https://iterm2.com/python-api/tutorial/running.html), [Settings › General](https://iterm2.com/documentation-preferences-general.html).
- **Apple:** [Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
- **Go, Rust, TypeScript:**
  - Go: [go.dev/VERSION](https://go.dev/VERSION?m=text) and the [Bubble Tea](https://github.com/charmbracelet/bubbletea), [Lip Gloss](https://github.com/charmbracelet/lipgloss), [huh](https://github.com/charmbracelet/huh) and [gum](https://github.com/charmbracelet/gum) READMEs; [go-plist](https://github.com/DHowett/go-plist).
  - Rust: [Ratatui `TestBackend`](https://docs.rs/ratatui/latest/ratatui/backend/struct.TestBackend.html); [plist crate](https://docs.rs/plist/latest/plist/).
  - TypeScript: [plist on npm](https://www.npmjs.com/package/plist); the [Ink](https://github.com/vadimdemedes/ink), [OpenTUI](https://github.com/sst/opentui) and [Clack](https://github.com/bombshell-dev/clack) READMEs; [Bun executables](https://github.com/oven-sh/bun/blob/main/docs/compiler/executables.mdx); [Deno compile](https://docs.deno.com/runtime/reference/cli/compile/).
- **CLI and agent guidance:** [clig.dev](https://clig.dev/); [Mistral: Spaces, a CLI built for humans and agents](https://mistral.ai/news/spaces); [Anthropic: Writing effective tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents); [AGENTS.md](https://agents.md/); [llms.txt](https://llmstxt.org/); [Cline: MCP marketplace](https://cline.bot/blog/introducing-the-mcp-marketplace-clines-new-app-store); [Claude Code skills](https://code.claude.com/docs/en/skills).
- **Secondary, for Terminal.app colour only:** [MacRumors, 2025-06-16](https://www.macrumors.com/2025/06/16/apples-terminal-app-macos-tahoe/).
