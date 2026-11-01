# Windows: which terminal app and shell to replace iTerm2 and Bash 5

Researched 2026-10-31 against these releases and sources:

- Windows Terminal stable [`v1.25.2733.0`](https://github.com/microsoft/terminal/releases/tag/v1.25.2733.0) (2026-10-02), its `main` settings schema [`doc/cascadia/profiles.schema.json`](https://github.com/microsoft/terminal/blob/main/doc/cascadia/profiles.schema.json) and the Microsoft Learn docs (MicrosoftDocs/terminal commits named under each link). Source links use `WT` = `https://github.com/microsoft/terminal/blob/v1.25.2733.0`.
- WezTerm: last tagged release [`20240203-110809-5046fc22`](https://github.com/wezterm/wezterm/releases/tag/20240203-110809-5046fc22) (2024-02-03); `main` at [`e68a8ec2`](https://github.com/wezterm/wezterm/tree/e68a8ec27727fbbda15e07f0a0737cd5e16481f6) (2026-10-26); wezterm.org docs. `WZ` = `https://github.com/wezterm/wezterm/blob/e68a8ec27727fbbda15e07f0a0737cd5e16481f6`.
- Alacritty [`v0.17.0`](https://github.com/alacritty/alacritty/releases/tag/v0.17.0) (2026-04-06), man page `extra/man/alacritty.5.scd` at that tag.
- Tabby [`v1.0.238`](https://github.com/Eugeny/tabby/releases/tag/v1.0.238) (2026-10-07). `TB` = `https://github.com/Eugeny/tabby/blob/v1.0.238`.
- Starship [`v1.27.0`](https://github.com/starship/starship/releases/tag/v1.27.0) (README at that tag, starship.rs docs); PowerShell [`v7.6.9`](https://github.com/PowerShell/PowerShell/releases/tag/v7.6.9); Nushell [`0.116.1`](https://github.com/nushell/nushell/releases/tag/0.116.1); Git for Windows [`v2.56.0.windows.4`](https://github.com/git-for-windows/git/releases/tag/v2.56.0.windows.4).
- Claude Code docs at code.claude.com (setup, tools reference, terminal configuration), fetched 2026-10-31.

Nothing here was run on Windows. Every Windows behavior below comes from docs, source or maintainer comments, except the facts under "Target machine", which the owner checked over SSH.

## Question

The owner wants SPRITE, NODE and PHOSPHOR on **native Windows** (WSL is not the main target). Which terminal app (replacing iTerm2) and which shell (replacing Bash 5) best match what this repo does with iTerm2 and Bash today? Four features are required:

1. **Light/dark palette swap.** The palette changes when Windows switches between light and dark mode (SPRITE has a palette pair: a Light palette and a Dimmed palette).
2. **Auto-swatches.** The terminal colors `#RRGGBB` hex codes in output without piping. Also 24-bit SGR, so the shell-side `hexswatch` filter works.
3. **Font fallback.** Share Tech Mono for text and JetBrains Mono Nerd Font Mono for icons and other non-ASCII glyphs, both in one profile.
4. **Live sync from the repo.** The terminal reloads a config file by itself after the repo writes it, and edits made in the terminal's own Settings UI can be brought back into the repo (as `sync.sh pull` does).

## Short answer

- **No Windows terminal does auto-swatches natively.** iTerm2's Change Style trigger plus `hex_sgr` has no built-in equivalent in Windows Terminal, WezTerm or Alacritty:
  - Windows Terminal tracks triggers in [#5916](https://github.com/microsoft/terminal/issues/5916), which is still open, on the Backlog milestone.
  - WezTerm's triggers request [#1759](https://github.com/wezterm/wezterm/issues/1759) is open. Its maintainer wrote "I don't really want to support functions that transform the output" (2022-03-31).
  - The only in-terminal route found is a **Tabby plugin**. Tabby has a `SessionMiddleware` that sees every output chunk before it is drawn (`TB/tabby-terminal/src/api/middleware.ts`), so a plugin could rewrite hex codes into SGR the way `hexswatch` does. That would color every code on a line, unlike iTerm2's one-per-trigger limit. It means writing and maintaining a plugin, and it is untested.
  - On any terminal, a PTY proxy that runs the shell and rewrites its output would also work. Python's `pty` module is Unix-only, so on Windows the proxy would need ConPTY. Untested.
  - The shell-side `hexswatch` filter works on every candidate. All of them render 24-bit SGR.
- **Windows Terminal meets the other three requirements:**
  - **Light/dark swap:** a `colorScheme` set to `{ "light": …, "dark": … }`, with the global theme set to follow the system.
  - **Font fallback:** a comma-separated `font.face` (since 1.21).
  - **Live sync:** it hot-reloads `settings.json` when that file changes. Its Settings UI writes to the same file, so a pull only has to read it back. The catch: `settings.json` must be a **real file**. With a symlink, Settings UI saves do not show up ([#17282](https://github.com/microsoft/terminal/issues/17282), open), and a save replaces a hard link with a new file ([#14730](https://github.com/microsoft/terminal/issues/14730)). That is the same "copy, don't link" rule iTerm2's DynamicProfiles already impose here.
- **WezTerm is the strongest config-as-code option:**
  - **Live sync:** `WEZTERM_CONFIG_FILE` can point straight into the repo, with no copy or symlink. Files pulled in with `require` are watched and reloaded too.
  - **Light/dark swap:** it reloads the config by itself when the OS appearance changes.
  - **Font fallback:** `font_with_fallback` can shrink the fallback font (`scale`), which matches iTerm2's 18 pt / 14 pt split. Windows Terminal cannot do that.
  - **Drawbacks:** no Settings UI at all (so nothing to pull), and no tagged release since 2024-02-03 (only nightly builds). Its themes apply per window, not per tab.
- **Alacritty fails two must-haves.** Its maintainers declined automatic light/dark switching ([#5999](https://github.com/alacritty/alacritty/issues/5999), [#7723](https://github.com/alacritty/alacritty/issues/7723)), and it has no configurable font fallback ([#957](https://github.com/alacritty/alacritty/issues/957), open).
- **Tabby:**
  - **Light/dark swap and font fallback:** yes, through `colorSchemeMode: auto` and a single `fallbackFont`.
  - **Live sync:** no file watcher on `config.yaml` was found in its source.
  - **Claude Code:** not on Claude Code's list of terminals where Shift+Enter works without setup.
- **Shell: Bash from Git for Windows (Git Bash) matches the repo best:**
  - It is Bash 5.3, so `bash/bashrc`, `hexswatch` (Perl ships with Git for Windows) and the Bash test suite carry over.
  - Claude Code on native Windows already uses Git Bash for its Bash tool.
  - Starship supports it through `starship init bash`.
- **PowerShell 7 is the native alternative:**
  - First-class Starship support, including a transient prompt, but no right prompt.
  - Claude Code has a PowerShell tool.
  - It would mean rewriting `bashrc`, `hexswatch` and the tests (Pester).
- **Nushell** is supported by Starship, but Claude Code does not list it as a supported shell, and nothing in the repo carries over.

**Recommended pair: Windows Terminal + Bash (Git Bash).**

- It meets must-haves 1, 3 and 4 natively, and it has a Settings UI, so pull keeps its meaning.
- It is already installed on the owner's PC, it is a stable release, and Claude Code's docs say Shift+Enter works there without setup.
- Git Bash keeps the repo's shell code, `hexswatch` and tests nearly as they are, and it is the shell Claude Code's Bash tool runs anyway.
- Auto-swatches must drop to the `hexswatch` pipe until Windows Terminal ships triggers (#5916) or a PTY proxy is built.

**Runner-up: WezTerm + Bash (Git Bash).**

- Better on font fallback (per-font scale) and on repo-driven reload (no copy step, no sync script).
- Ranked second because it has no tagged release for 2.7 years, no Settings UI, per-window rather than per-tab themes, and it still has no auto-swatches.

If auto-swatches outweigh everything else, **Tabby + a custom output-rewriting plugin** is the only candidate where they can live inside the terminal. That has to be weighed against no live reload of `config.yaml` and an unproven plugin.

## Target machine

Owner's machine, 2026-10-31, checked over SSH:

| Item | State |
|---|---|
| OS | Windows 11 Pro 10.0.26200 |
| Windows Terminal | 1.24.12741.0 installed. `settings.json` is a real file, not a link. Only the WSL fragment exists. |
| Shells | PowerShell 7.6.9 (`pwsh`); Windows PowerShell 5.1 (the OpenSSH default shell); Git for Windows with `C:\Program Files\Git\bin\bash.exe`. `C:\Windows\System32\bash.exe` is the WSL launcher, not Git Bash. |
| Tools | Python 3.13, winget. No scoop or choco. |
| Developer Mode | On, so unprivileged symlinks work. |
| Appearance | Windows apps in dark mode |
| Fonts | JetBrains Mono Nerd Font (including the Mono variant) installed. **Share Tech Mono not installed.** |
| Not installed | WezTerm, Alacritty, Nushell, Starship |
| Claude Code | Native install at `%USERPROFILE%\.local\bin\claude.exe` |
| Repo | Cloned at `%USERPROFILE%\.terminal` on `master` |

How these facts weigh:

- Windows Terminal 1.24 already has everything cited below (font fallback since 1.21; relative media paths since 1.24).
- Git Bash is in place, so Claude Code already uses it for its Bash tool.
- Share Tech Mono and Starship must be installed before any theme can be checked.
- Because `C:\Windows\System32\bash.exe` is WSL, profiles and scripts must name `C:\Program Files\Git\bin\bash.exe` explicitly.

## Findings

### 1. Light/dark palette swap

**Windows Terminal: yes.**

- A profile's `colorScheme` takes either a name or an object `{"light": "<scheme>", "dark": "<scheme>"}`. With the object form, "the Terminal will automatically switch between the two given color schemes depending on the theme of the application" ([Appearance profile settings](https://learn.microsoft.com/en-us/windows/terminal/customize-settings/profile-appearance), MicrosoftDocs commit [`5b3d5ebd`](https://github.com/MicrosoftDocs/terminal/blob/5b3d5ebdf35b2c5a73f6e8565ad0d8fc9e74a942/TerminalDocs/customize-settings/profile-appearance.md)). The schema's `SchemePair` definition confirms this.
- **Catch:** it follows `theme.applicationTheme`, whose default is `"dark"` ([Themes](https://learn.microsoft.com/en-us/windows/terminal/customize-settings/themes), commit [`5a419e8c`](https://github.com/MicrosoftDocs/terminal/blob/5a419e8cc032ec212dd620fabfb178a91b6907dc/TerminalDocs/customize-settings/themes.md)). The global `"theme"` must be `"system"` (or a `{light, dark}` pair) for the scheme to follow Windows. Not tested.
- **What this means for the repo:** SPRITE becomes two schemes, `SPRITE Light` and `SPRITE Dimmed`. NODE and PHOSPHOR each become one scheme, named by a plain string.

**WezTerm: yes, via Lua.**

- `wezterm.gui.get_appearance()` returns the OS appearance, and "wezterm is able to detect when the appearance has changed and will reload the configuration when that happens" ([get_appearance](https://wezterm.org/config/lua/wezterm.gui/get_appearance.html)).
- The page does not single out Windows. Not tested on Windows.

**Tabby: yes, but the scope is unverified.**

- `ThemesService._getActiveColorScheme` picks `terminal.lightColorScheme` when `appearance.colorSchemeMode` is `light`, or when it is `auto` and Electron's `nativeTheme.shouldUseDarkColors` is false. Otherwise it picks `terminal.colorScheme` (`TB/tabby-core/src/services/themes.service.ts#L204-L217`, `TB/tabby-electron/src/services/platform.service.ts#L368-L374`).
- Not verified: whether this switches live when the OS mode changes, and whether a profile can override the light/dark pair.

**Alacritty: no, by maintainer decision.**

- Closed with "There is no desire to add this" ([#5999](https://github.com/alacritty/alacritty/issues/5999), chrisduerr, 2022-04-16) and "Not interested in handling this inside of Alacritty" ([#7723](https://github.com/alacritty/alacritty/issues/7723), 2024-02-12).
- The suggested workaround is an external script that swaps an `import`ed file, which live reload then picks up.

### 2. Auto-swatches and 24-bit color

**Windows Terminal: no triggers.**

- A request to color output by a user regex ([#16604](https://github.com/microsoft/terminal/issues/16604)) was closed as a duplicate of [#5916](https://github.com/microsoft/terminal/issues/5916), "Triggers (Including Text Strings) and Actions", which is open on the Backlog milestone (lhecker, 2024-01-26: "We're tracking something like this over at #5916").
- None of the stable or preview release notes from 1.21 to 1.26 mention triggers or output highlighting (grepped all 40 latest release bodies).
- The settings schema has no such key.
- **24-bit color: yes.** The Windows console has rendered 24-bit color since Windows 10 Insider build 14931 ([devblog, 2016-09-22](https://devblogs.microsoft.com/commandline/24-bit-color-in-the-windows-console/)).
- **Catch:** Windows Terminal does **not** set `COLORTERM=truecolor`. [#11057](https://github.com/microsoft/terminal/issues/11057) is open, though maintainers said they are "cool with this now" (zadjii-msft, 2021-08-30), and PR [#20420](https://github.com/microsoft/terminal/pull/20420), which would have set it, was closed without merging. `hexswatch` writes SGR unconditionally, so it is not affected. Tools that check `COLORTERM` (Starship does not need it) can get it from the profile's `environment` key (schema: "Key-value pairs representing environment variables to set").

**WezTerm: no triggers. Lua cannot restyle cells.**

- In [#1759](https://github.com/wezterm/wezterm/issues/1759) the maintainer floated changing cell attributes at render time through hyperlink-style rules, but declined output transforms (quoted in the Short answer). The issue is open with no milestone.
- WezTerm sets `COLORTERM=truecolor` for every spawned command (`WZ/config/src/config.rs#L1618`).

**Tabby: possible through a plugin. Untested.**

- `SessionMiddlewareStack` passes each output `Buffer` through `feedFromSession` before `outputToTerminal$` reaches xterm.js (`TB/tabby-terminal/src/api/middleware.ts`; `TB/tabby-terminal/src/session.ts#L17`, `#L35-L40`, `#L65-L66`). A middleware can therefore rewrite `#RRGGBB` to `ESC[48;2;R;G;Bm#RRGGBB ESC[39;49m` exactly as `hexswatch` does.
- **What that would give:** every match on a line, in normal output and in full-screen apps.
- **What a plugin would have to handle:**
  - It must buffer across chunk boundaries, because a hex code or an escape sequence can be split between chunks.
  - It must not touch escape sequences or OSC payloads.
- The third-party [tabby-highlight](https://github.com/moemoechu/tabby-highlight) plugin shows that regex coloring in Tabby is practical. Its README describes fixed per-keyword colors, though, not a color taken from the match. Not evaluated further.

**Alacritty: no.** Its regex `hints` are for keyboard selection and launching, and their colors are fixed in `[colors.hints]` (`alacritty.5.scd`, `*hints*` section).

**Any terminal: a PTY proxy.**

- Running the shell under a small proxy that forwards input and rewrites output would put auto-swatches into Windows Terminal or WezTerm.
- Python's [`pty`](https://docs.python.org/3/library/pty.html) is Unix-only, so on Windows this needs the ConPTY API (`CreatePseudoConsole`) through `ctypes` or a compiled helper.
- It would have to forward resizes and keep Claude Code's full-screen rendering intact.
- Not researched further and untested. Listed under Open questions.

**Shell-side `hexswatch`.** It works anywhere 24-bit SGR renders: all four candidates.

- **Git Bash:** the existing Perl version should run unchanged. Git for Windows "is distributed with … Bash, zlib, curl, tcl/tk, perl, MSYS2" ([ReleaseNotes.md](https://github.com/git-for-windows/build-extra/blob/main/ReleaseNotes.md)). Not run.
- **PowerShell 7:** it needs a port (a `-replace` with a script block over each pipeline line). Not written or tested.

### 3. Font fallback (two fonts in one profile)

The repo today has `"Normal Font": "ShareTechMono-Regular 18"` and `"Non Ascii Font": "JetBrainsMonoNFM-Regular 14"` with `Use Non-ASCII Font` on (`themes/*/profile.json`). iTerm2 sends every non-ASCII character to the second font, at its own size.

**Windows Terminal: yes, since 1.21, by missing glyph rather than by character class.**

- The 1.21 release notes say "`{profile}.font.face` now supports comma-separated face names … Metrics will be based on your primary font" ([v1.21.1272.0](https://github.com/microsoft/terminal/releases/tag/v1.21.1272.0), PR [#16821](https://github.com/microsoft/terminal/pull/16821)).
- The source resolves "a comma-separated font list similar to CSS' font-family property … All remaining fonts are 'secondary' fonts used for font fallback" (`WT/src/renderer/atlas/AtlasEngine.api.cpp#L649-L652`).
- So `"face": "Share Tech Mono, JetBrainsMono NFM"` gives Nerd Font icons from the second font. That is equivalent here, because Share Tech Mono has no icon glyphs.
- **Two differences from iTerm2:**
  - There is no separate size for the fallback font (the docs and schema list only `face`, `size`, `weight`, `features`, `axes`, `builtinGlyphs`, `colorGlyphs`).
  - "Built-in Glyphs" (`font.builtinGlyphs`, default `true`) draws box-drawing and Powerline symbols itself, instead of using the Nerd Font's ([1.21 notes](https://github.com/microsoft/terminal/releases/tag/v1.21.1272.0)). That may change how SPRITE's panel separators look. Not tested.
- The exact family name to put in `face` on Windows ("JetBrainsMono NFM" or another spelling) has not been checked.

**WezTerm: yes, with per-font scale.** `wezterm.font_with_fallback { 'Share Tech Mono', { family = 'JetBrainsMono Nerd Font Mono', scale = 0.78 } }` matches iTerm2's 18/14 ratio. `scale` "cannot influence font metrics" and needs build 20220408 or later ([font_with_fallback](https://wezterm.org/config/lua/wezterm/font_with_fallback.html)).

**Tabby: one fallback font.** `terminal.font` plus `terminal.fallbackFont` (`TB/tabby-terminal/src/config.ts#L20-L31`). Enough for two fonts. How it is applied (xterm.js font-family list) was not traced.

**Alacritty: no configuration.** [#957](https://github.com/alacritty/alacritty/issues/957) "RFC: Font Configuration" is open, and the v0.17.0 man page has no fallback key.

### 4. Live sync, Settings UI pull, symlinks

**Windows Terminal.**

- **Where the file lives:** `settings.json` is at `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json` for the Store build, or `%LOCALAPPDATA%\Microsoft\Windows Terminal\settings.json` for unpackaged builds ([Install](https://learn.microsoft.com/en-us/windows/terminal/install), commit [`eef3334a`](https://github.com/MicrosoftDocs/terminal/blob/eef3334aa62933c168521f13ab2cca28c9d93c47/TerminalDocs/install.md)).
- **Reload:** saving the file updates open windows ([Color schemes](https://learn.microsoft.com/en-us/windows/terminal/customize-settings/color-schemes): "Once you save this file, Windows Terminal will update any open window").
- **Symlinks break it.**
  - Windows Terminal watches the *directory*, not the file. A maintainer explained that following the link would mean watching "somewhere crazy … like the user's home directory" ([#6209](https://github.com/microsoft/terminal/issues/6209), zadjii-msft, 2020-05-27, quoting [#1812](https://github.com/microsoft/terminal/issues/1812)).
  - With `settings.json` as a symlink, Settings UI saves appear to do nothing: "my working theory is that it _is_ saving but it is not reloading" ([#17282](https://github.com/microsoft/terminal/issues/17282), DHowett, 2024-07-03; open).
  - A hard link is replaced on every save, because Windows Terminal writes atomically (lhecker, [#14730](https://github.com/microsoft/terminal/issues/14730), 2023-01-25, pointing at `FileUtils.cpp`).
  - The older bug, where the Settings editor erased a symlink, was fixed in 1.10/1.11 ([#10787](https://github.com/microsoft/terminal/issues/10787) via #10908). The reload problem remains.
- **So:** keep `settings.json` a real file. A Windows `sync` would:
  - **push:** merge each theme's profile (matched by a fixed GUID, as `install.sh` records iTerm2 GUIDs) and its schemes into `settings.json`; Windows Terminal reloads by itself.
  - **pull:** read the profile and its schemes back out of `settings.json` by GUID.
  - Unlike a DynamicProfiles file, `settings.json` also holds every other profile and the global settings, so a sync must edit only the theme's own entries. Untested design.
- **Fragments.** Profiles and schemes can live in `%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\{app-name}\*.json` ([JSON fragment extensions](https://learn.microsoft.com/en-us/windows/terminal/json-fragment-extensions), commit [`eef3334a`](https://github.com/MicrosoftDocs/terminal/blob/eef3334aa62933c168521f13ab2cca28c9d93c47/TerminalDocs/json-fragment-extensions.md)). The docs do not say:
  - whether fragments hot-reload, or are read only at startup;
  - where Settings UI edits to a fragment profile are stored.
  
  Both are open questions. A fragment would be the cleanest way to keep repo-owned profiles out of `settings.json`.
- **Per-theme prompt.** `bash/bashrc` picks Starship's config from `ITERM_PROFILE`. In Windows Terminal, each theme's profile can set `"environment": {"STARSHIP_CONFIG": "…\\themes\\<theme>\\starship.toml"}` instead (schema `environment` key).

**WezTerm.**

- **Config location:** checked in order: `--config-file`, `WEZTERM_CONFIG_FILE`, `wezterm.lua` beside the exe, `$XDG_CONFIG_HOME/wezterm/wezterm.lua`, `$HOME/.config/wezterm/wezterm.lua`, then `%USERPROFILE%\.wezterm.lua` ([Configuration files](https://wezterm.org/config/files.html)).
- **What it watches** (`WZ/config/src/lib.rs#L589-L638`):
  - the loaded file;
  - its parent directory, "for folks that do things with symlinks" (skipped when the parent is the home directory, [#1895](https://github.com/wezterm/wezterm/issues/1895));
  - every path registered with `wezterm.add_to_config_reload_watch_list`, which since 20220807 runs automatically on `require` ([docs](https://wezterm.org/config/lua/wezterm/add_to_config_reload_watch_list.html)).
- So the config can live in the repo, and the repo's palettes can be `require`d or read.
- **No symlink needed:** set the user environment variable `WEZTERM_CONFIG_FILE` to the repo path, or make `.wezterm.lua` a one-line `dofile`.
- **No Settings UI exists,** so a pull has nothing to bring back.
- **Per-window, not per-tab:** themes are chosen per window through `window:set_config_overrides` ("override configuration on a per-window basis", [docs](https://wezterm.org/config/lua/window/set_config_overrides.html)) or through launch-menu entries. iTerm2 picks a profile per tab or window.

**Tabby.**

- **Config file and writes:** config is `config.yaml` under `TABBY_CONFIG_DIRECTORY`, written with `atomically.writeFile` plus a `.backup` copy (`TB/app/lib/config.ts#L4-L32`).
- **No watcher found:** code search found no watcher on it. The only `fs.watch` is in `tabby-electron/src/sftpContextMenu.ts`. So edits made outside Tabby are probably not picked up live. Inferred from search, not tested.
- Atomic writes would also replace a symlink (inferred from how atomic writes work, not tested).

**Alacritty.** It has `live_config_reload` and `import` (man page), but no Settings UI.

**Windows symlinks in general.**

- `CreateSymbolicLinkW` needs `SYMBOLIC_LINK_FLAG_ALLOW_UNPRIVILEGED_CREATE`, and "Developer Mode must first be enabled", to create links without elevation ([CreateSymbolicLinkW](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-createsymboliclinkw)). Developer Mode is on on the target machine.
- **In Git Bash:** `ln -s` makes copies, not links, by default ([Git for Windows: Symbolic Links](https://gitforwindows.org/symbolic-links)). MSYS2's default is `winsymlinks:deepcopy`, and `MSYS=winsymlinks:nativestrict` gives native links ([MSYS2 symlinks](https://www.msys2.org/docs/symlinks/)).
- **In git:** symlinks in the repo need `core.symlinks=true` (same Git for Windows page).
- **For `install.sh`:** a Windows port must set `MSYS=winsymlinks:nativestrict` or call `mklink`. Otherwise `~/.bashrc` would silently become a stale copy.

### 5. Shells and Starship

| Shell | Starship init | Quirks (Starship docs) | Carries over from repo |
|---|---|---|---|
| Bash (Git Bash) | `eval "$(starship init bash)"` ([README v1.27.0](https://github.com/starship/starship/blob/v1.27.0/README.md)) | Transient and right prompts need ble.sh ([Advanced config](https://starship.rs/advanced-config/)). Same as macOS today. | `bash/bashrc`, `bash/bash_profile`, `hexswatch`, the tests. Git for Windows 2.56 ships Bash 5.3.20 ([ReleaseNotes.md](https://github.com/git-for-windows/build-extra/blob/main/ReleaseNotes.md)). |
| PowerShell 7 | `Invoke-Expression (&starship init powershell)` in `$PROFILE` | `Enable-TransientPrompt` works natively. `right_format` is **not** supported in PowerShell ("currently supported for … elvish, fish, zsh, xonsh, cmd, nushell, bash"). Pre-prompt hook is `Invoke-Starship-PreCommand`. | Only the `starship.toml` files, which are shell-neutral. The repo's prompts do not use `right_format` (grep of `themes/*/starship.toml`). |
| Nushell | Write `starship init nu` to `vendor/autoload/starship.nu`; "Only Nushell v0.96+ is supported" | Supports a right prompt. No transient-prompt section in the docs. | Only `starship.toml` |
| Cmd + Clink | `starship.lua` loaded by Clink v1.2.30+ | Transient prompt via Clink | Nothing |

- **Starship hex values:** Starship reads the same `starship.toml`, so ANSI names follow the Windows Terminal or WezTerm scheme exactly as they follow the iTerm2 palette. SPRITE's fixed-hex panels stay fixed.
- **Under Git Bash:** Starship's speed is unverified. The FAQ has no Windows notes, only `command_timeout` and `starship timings` ([FAQ](https://starship.rs/faq/)).

### 6. Other theming

| Feature | iTerm2 today (repo) | Windows Terminal | WezTerm | Tabby | Alacritty |
|---|---|---|---|---|---|
| Opacity / blur | Transparency ≈0.01, Blur on, radius 4 | `opacity` 0–100 plus `useAcrylic`. Unblurred opacity is Windows 11 only. Mica in the theme (build ≥22621). ([Appearance](https://learn.microsoft.com/en-us/windows/terminal/customize-settings/profile-appearance), [Themes](https://learn.microsoft.com/en-us/windows/terminal/customize-settings/themes)) | `window_background_opacity` plus `win32_system_backdrop` = `Acrylic` / `Mica` / `Tabbed` (since 20230712) ([docs](https://wezterm.org/config/lua/config/win32_system_backdrop.html)) | Not researched | `opacity`; `blur` "works on macOS/KDE Wayland" (man page) |
| Cursor shape | NODE `Cursor Type` 2 (box); others use the default | `cursorShape`: bar, vintage, underscore, filledBox, emptyBox, doubleUnderscore | `default_cursor_style`: Steady/Blinking × Block/Underline/Bar ([docs](https://wezterm.org/config/lua/config/default_cursor_style.html)) | `terminal.cursor`, `cursorBlink` (`config.ts#L30-L31`) | `cursor.style.shape` and `blinking` (man page) |
| Cursor blink | PHOSPHOR blinks; SPRITE and NODE do not | **No per-profile setting.** [#1379](https://github.com/microsoft/terminal/issues/1379) open; PR [#20815](https://github.com/microsoft/terminal/pull/20815) (`cursorBlinkInterval`) closed unmerged on 2026-10-19. Workaround: the shell sends DECSCUSR (untested). | Part of the cursor style | `cursorBlink` | `blinking` |
| Tab color | `Use Tab Color` on | Profile `tabColor`; theme `tab.background` can be `terminalBackground` | `colors.tab_bar` (retro) or `window_frame` (fancy) ([Appearance](https://wezterm.org/config/appearance.html)) | Not researched | No tabs |
| Background image | None | `backgroundImage` and its alignment, stretch and opacity keys. Paths relative to `settings.json` since 1.24. | `window_background_image` / background layers | Not researched | No |
| Color-scheme format | Profile keys `Ansi N Color (Light)` / `(Dark)`; `.itermcolors` presets | JSON object in `schemes` (or a fragment): `name`, `foreground`, `background`, `cursorColor`, `selectionBackground`, `black` … `brightWhite` ([Color schemes](https://learn.microsoft.com/en-us/windows/terminal/customize-settings/color-schemes)) | TOML `[colors]` files in `color_scheme_dirs`, or a Lua `color_schemes` table | YAML in `config.yaml` (`customColorSchemes`) | TOML `[colors]` |

**Color-scheme keys:** iTerm2 profile keys such as Bold, Link and Cursor Text colors have no slot in a Windows Terminal scheme, which has only the 20 keys listed. A build step would map `palette.json` onto those keys and drop the rest. The mapping has not been designed.

### 7. Test suite on Windows

- `tests/run.sh` needs Bash 5, Python 3 standard library and `starship`. Git Bash provides Bash 5.3, and Python 3.13 is installed on the target machine. Starship is not installed yet.
- The suite itself is iTerm2-specific: `sync.sh` hard-codes `$HOME/Library/Application Support/iTerm2/DynamicProfiles`, and the tests assert profile keys in iTerm2's format. A Windows target would add new sync and build code and tests. The harness (temporary repo copy, temporary `HOME`) carries over.
- **Unverified on Windows:**
  - whether `python3` resolves in Git Bash (the python.org installer provides `python` and `py`);
  - CRLF handling under `core.autocrlf`;
  - MSYS path conversion when paths are passed to native `python.exe`.
- **If PowerShell is the shell:** a native suite would use Pester. Windows ships Pester 3.4.0, which cannot be updated with `Update-Module`. Current Pester installs side by side with `Install-Module Pester -Force -SkipPublisherCheck` and supports PowerShell 7.4+ and 5.1 ([Pester installation](https://pester.dev/docs/introduction/installation)).

### 8. Claude Code on Windows

- **Native Windows is supported.** Supported shells are "Bash, Zsh, PowerShell, or CMD" ([Setup](https://code.claude.com/docs/en/setup)).
- **Git Bash:** with Git for Windows, "Claude Code uses Git Bash for the Bash tool". If it cannot find Git Bash, set `CLAUDE_CODE_GIT_BASH_PATH`, e.g. `C:\\Program Files\\Git\\bin\\bash.exe`. The Monitor tool needs Git Bash on Windows ([Tools reference](https://code.claude.com/docs/en/tools-reference)).
- **PowerShell tool:**
  - It is on by default alongside Bash for claude.ai and Console accounts, and auto-detects `pwsh.exe` before `powershell.exe`. "When the tool is enabled, Claude treats PowerShell as the primary shell."
  - `"defaultShell": "powershell"` routes `!` commands through PowerShell.
  - Known preview limitations: "PowerShell profiles are not loaded"; no sandboxing on Windows (Tools reference).
- **Whichever interactive shell is chosen,** Claude Code's own tool shell is Git Bash and/or PowerShell. Choosing Git Bash interactively keeps the owner's shell and Claude's Bash tool the same. Nushell would differ from both.
- **Terminals:**
  - Shift+Enter works without setup in WezTerm and Windows Terminal, and in Alacritty 0.16+ with Claude Code v2.1.269+ ([Terminal configuration](https://code.claude.com/docs/en/terminal-config)). Tabby is not listed, so Ctrl+J or `\`+Enter work there.
  - On Windows a `^H` Backspace is read as Ctrl+Backspace unless `TERM_PROGRAM=mintty` or `TERM=cygwin`. `CLAUDE_CODE_BS_AS_CTRL_BACKSPACE=0` fixes terminals that send `^H` (same page).
- **Auto-swatches in Claude Code:** they reach Claude Code's screen only through an output-rewriting layer (Tabby middleware or a PTY proxy), as `Enable Triggers in Interactive Apps` does in iTerm2. A `hexswatch` pipe does not reach it.

## Comparison

Must-haves first. "Native" means built in or documented config; "plugin" means code the repo would have to write.

| | Windows Terminal | WezTerm | Tabby | Alacritty |
|---|---|---|---|---|
| 1. Light/dark swap | **Yes**: `colorScheme {light, dark}`; set global `theme` to `system` | **Yes**: `get_appearance()`, auto-reload on OS change | **Yes**: `colorSchemeMode: auto` (per-profile and live switch unverified) | **No** (declined) |
| 2a. Auto-swatches in terminal | **No** (#5916 backlog) | **No** (#1759; maintainer against output transforms) | **Plugin** (`SessionMiddleware`), untested | **No** |
| 2b. 24-bit SGR for `hexswatch` | Yes (`COLORTERM` not set) | Yes (`COLORTERM=truecolor`) | Yes (xterm.js; not separately verified) | Yes (not separately verified) |
| 3. Two-font fallback | **Yes**: comma list since 1.21; no per-font size; built-in Powerline glyphs | **Yes**: `font_with_fallback` with `scale` | **Yes**: `fallbackFont` (one) | **No** |
| 4a. Reload after repo writes | **Yes**, real file only (symlink breaks reload) | **Yes**, config can live in the repo; `require`d files watched | **No watcher found** | Yes (`live_config_reload`) |
| 4b. Settings UI → repo pull | **Yes**: UI writes `settings.json`; pull by GUID | n/a (no UI) | UI writes `config.yaml`; pull possible | n/a (no UI) |
| Per-tab themes (profiles) | Yes | Per window | Yes (profiles) | No tabs |
| Release status | Stable 1.25 (2026-10-02); 1.24 on target | Nightly only since 2024-02-03 | 1.0.238 (2026-10-07) | 0.17.0 (2026-04-06) |
| Claude Code Shift+Enter | Works without setup | Works without setup | Not listed | 0.16+ with CC v2.1.269+ |
| Installed on target | Yes (1.24.12741.0) | No | No | No |

| | Bash (Git Bash) | PowerShell 7 | Nushell |
|---|---|---|---|
| Starship | Yes (bash init) | Yes; transient prompt; no right prompt | Yes (v0.96+) |
| Repo code reuse | `bashrc`, `hexswatch` (Perl bundled), tests | Rewrite all; Pester | Rewrite all |
| Claude Code | Its Bash tool runs Git Bash | PowerShell tool (profiles not loaded) | Not a listed shell |
| Installed on target | Yes | Yes (7.6.9) | No |

## Open questions

- **Windows Terminal fragments:** do they hot-reload, and where are Settings UI edits to a fragment profile stored? If they reload and UI edits land in `settings.json` as `updates`, a fragment could hold the repo-owned profile and schemes while a pull reads the overrides. Not documented.
- **Windows Terminal `applicationTheme: system`:** confirm the scheme pair really switches when Windows changes mode while a window is open. Not tested.
- **Built-in glyphs:** does `font.builtinGlyphs: true` change SPRITE's or PHOSPHOR's Powerline panel separators? Does the fallback glyph size look right at a single `size`? What is the exact Windows family name of JetBrains Mono NFM?
- **PTY proxy for auto-swatches:** is a ConPTY proxy (Python `ctypes` or a small compiled helper) reliable enough to sit under Claude Code, including resize and chunk-split escape sequences? Is there a maintained one?
- **Tabby:** does `colorSchemeMode: auto` switch live? Can a profile override the scheme pair? Does it really never reload `config.yaml` after an outside write? Can a plugin's middleware be installed from a local path the repo controls?
- **Git Bash:** Starship latency per prompt; `python3` on PATH; how `bash/bashrc` should detect the theme (`STARSHIP_CONFIG` from the Windows Terminal profile's `environment`, in place of `ITERM_PROFILE`); CRLF and `core.symlinks` settings for the clone.
- **Cursor blink:** in Windows Terminal, does a DECSCUSR steady-cursor sequence from the prompt keep SPRITE's and NODE's cursor from blinking, given the system blink setting?
- **Other terminals** (Hyper, Rio, Warp, mintty) were not researched. Any with an output-transform hook could be a second auto-swatch route.

## Sources

- Windows Terminal docs (Microsoft Learn; MicrosoftDocs/terminal commits as listed):
  - Appearance: https://learn.microsoft.com/en-us/windows/terminal/customize-settings/profile-appearance
  - Themes: https://learn.microsoft.com/en-us/windows/terminal/customize-settings/themes
  - Color schemes: https://learn.microsoft.com/en-us/windows/terminal/customize-settings/color-schemes
  - JSON fragments: https://learn.microsoft.com/en-us/windows/terminal/json-fragment-extensions
  - Install / settings.json paths: https://learn.microsoft.com/en-us/windows/terminal/install
- Windows Terminal source and schema:
  - `src/renderer/atlas/AtlasEngine.api.cpp` at `v1.25.2733.0`
  - `doc/cascadia/profiles.schema.json` on `main`
- Windows Terminal release notes:
  - v1.21.1272.0 (font fallback, built-in glyphs): https://github.com/microsoft/terminal/releases/tag/v1.21.1272.0
  - All releases v1.21–v1.26: https://github.com/microsoft/terminal/releases
- Windows Terminal issues and PRs:
  - #5916 https://github.com/microsoft/terminal/issues/5916
  - #16604 https://github.com/microsoft/terminal/issues/16604
  - #11057 https://github.com/microsoft/terminal/issues/11057
  - #20420 https://github.com/microsoft/terminal/pull/20420
  - #17282 https://github.com/microsoft/terminal/issues/17282
  - #14730 https://github.com/microsoft/terminal/issues/14730
  - #10787 https://github.com/microsoft/terminal/issues/10787
  - #6209 https://github.com/microsoft/terminal/issues/6209
  - #1379 https://github.com/microsoft/terminal/issues/1379
  - #20815 https://github.com/microsoft/terminal/pull/20815
  - #16821 https://github.com/microsoft/terminal/pull/16821
- 24-bit color in the Windows console: https://devblogs.microsoft.com/commandline/24-bit-color-in-the-windows-console/
- WezTerm docs:
  - Config files: https://wezterm.org/config/files.html
  - get_appearance: https://wezterm.org/config/lua/wezterm.gui/get_appearance.html
  - font_with_fallback: https://wezterm.org/config/lua/wezterm/font_with_fallback.html
  - win32_system_backdrop: https://wezterm.org/config/lua/config/win32_system_backdrop.html
  - default_cursor_style: https://wezterm.org/config/lua/config/default_cursor_style.html
  - Appearance: https://wezterm.org/config/appearance.html
  - set_config_overrides: https://wezterm.org/config/lua/window/set_config_overrides.html
  - add_to_config_reload_watch_list: https://wezterm.org/config/lua/wezterm/add_to_config_reload_watch_list.html
- WezTerm source and issues:
  - `config/src/lib.rs` and `config/src/config.rs` at `e68a8ec2`
  - Triggers issue #1759: https://github.com/wezterm/wezterm/issues/1759
- Alacritty:
  - `extra/man/alacritty.5.scd` at `v0.17.0`
  - Issues #5999, #7723, #957: https://github.com/alacritty/alacritty/issues
- Tabby: at `v1.0.238`
  - `tabby-terminal/src/config.ts`, `tabby-terminal/src/api/middleware.ts`, `tabby-terminal/src/session.ts`
  - `tabby-core/src/services/themes.service.ts`, `tabby-electron/src/services/platform.service.ts`
  - `app/lib/config.ts`
  - tabby-highlight README: https://github.com/moemoechu/tabby-highlight
- Starship:
  - README at v1.27.0: https://github.com/starship/starship/blob/v1.27.0/README.md
  - Advanced config: https://starship.rs/advanced-config/
  - FAQ: https://starship.rs/faq/
- Git for Windows and MSYS2:
  - Release notes: https://github.com/git-for-windows/build-extra/blob/main/ReleaseNotes.md
  - Symbolic links: https://gitforwindows.org/symbolic-links
  - MSYS2 symlinks: https://www.msys2.org/docs/symlinks/
- Windows symlinks and Developer Mode:
  - https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-createsymboliclinkw
  - https://learn.microsoft.com/en-us/windows/advanced-settings/developer-mode
- Python `pty` (Unix only): https://docs.python.org/3/library/pty.html
- Pester installation: https://pester.dev/docs/introduction/installation
- Claude Code docs:
  - Setup: https://code.claude.com/docs/en/setup
  - Tools reference: https://code.claude.com/docs/en/tools-reference
  - Terminal configuration: https://code.claude.com/docs/en/terminal-config
- Owner's machine, 2026-10-31 (SSH check relayed by the coordinator): the "Target machine" section.
