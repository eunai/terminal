# Similar setup systems: what to adopt, what to copy, what to avoid

Researched 2026-11-11. Activity (last push, latest release, licence, archived) was read that day with `gh api repos/<owner>/<repo>` and `gh api repos/<owner>/<repo>/releases/latest`, not from memory. iTerm2 claims cite the source at tag [`v3.7.7`](https://github.com/gnachman/iTerm2/tree/v3.7.7) (commit `e0025340`), the version installed on this Mac. The earlier note [default-profile-inheritance-and-font-size](../20261111_0916-default-profile-inheritance-and-font-size/README.md) also uses that tag.

**Scope.** macOS and iTerm2 only. Windows Terminal is about to leave the repo and was not researched. The plan under study: a capture command, an approve command, a reset-and-install command (iTerm2 by default; the shell and prompt parts optional), a restore command, a theme preview during installation, a settings reference, and an install path for coding agents as well as for people.

**How the claims were checked.** Every claim about a project comes from that project's repository, documentation site or issue tracker, and is linked. Four research passes (installers, dotfiles managers, theme distributions, iTerm2 tooling) gathered the material. Key claims were then rechecked directly:

- the Mackup link-mode warning and `iterm2.cfg`;
- chezmoi issue 3650;
- the colors in Dracula's iTerm2 preset;
- the state of tinted-terminal issue 14;
- iTerm2's import code in `ImportExport.swift` and its syncable-key rule in `iTermRemotePreferences.m`;
- Omarchy's `omarchy-refresh-config`;
- the activity of every repo in the table.

Nothing was installed or run. Anything not confirmed from a primary source is marked **unverified**; a conclusion drawn from reading code is marked **inferred**.

Terms follow [GLOSSARY.md](../../../GLOSSARY.md). Watch two pairs:

- The **parent profile** is the iTerm2 profile named "Default"; the **default profile** is PHOSPHOR.
- A **capture** reads the parent profile and chosen app settings into a **pending capture**; a **pull** brings a **Settings edit** of one theme's live profile into the repo.

## Question

Which existing projects do something like this, how do they do it, and what should this repo copy or avoid?

1. Does an existing tool already do what the owner wants, so that the repo should adopt it instead of building it? A verdict per feature.
2. Which design patterns recur in the successful projects and fit this repo?
3. Which mistakes or complaints recur?
4. Which three to five projects should the owner read first, and what to look at in each?

## Short answer

### Build or adopt, per feature

No project found does the core of the plan: a key-level capture of iTerm2's parent profile and app settings, an approve step, and a baseline with a theme overlay. The generic tools treat `com.googlecode.iterm2.plist` as one opaque file, and that breaks because iTerm2 rewrites it. **Build every feature, small and on top of what the repo already has (`sync.sh`, `iterm2/build.py`, Dynamic Profiles). Copy designs from the projects below, but adopt no tool as a dependency.**

| Feature | Verdict | Why, and what to borrow |
|---|---|---|
| **Capture** | Build | Mackup and chezmoi copy the whole plist, with no way to pick keys ([Mackup `iterm2.cfg`](https://github.com/lra/mackup/blob/master/src/mackup/applications/iterm2.cfg); [chezmoi #3650](https://github.com/twpayne/chezmoi/issues/3650): the plist shows as changed right after `chezmoi add`). Borrow three things. iTerm2's own rule for which keys travel between Macs: it drops the `NS`, `SU`, `NoSync` and `UK` prefixes and an exempt list ([`iTermRemotePreferences.m#L221-L248`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m#L221-L248)). The before/after `defaults read` diff of [macos-defaults `diff.sh`](https://github.com/yannbertrand/macos-defaults/blob/main/diff.sh). The noise filters of [defaults2nix](https://github.com/joshryandavis/defaults2nix) (`-filter dates,state,uuids`). |
| **Approve** | Build | Nothing models a pending stage. The nearest is chezmoi's `re-add` (target back into the source) ([re-add.md](https://github.com/twpayne/chezmoi/blob/master/assets/chezmoi.io/docs/reference/commands/re-add.md)). Approve can be: show a semantic diff of pending capture against baseline (as XML via `plutil -convert xml1`, as [chezmoi's diff docs](https://github.com/twpayne/chezmoi/blob/master/assets/chezmoi.io/docs/user-guide/tools/diff.md) do), then move the capture into the baseline and commit. |
| **Reset-and-install** | Build (extend `sync.sh`) | No tool installs only iTerm2 profiles, and none backs up the plist safely. For the themes, Dynamic Profiles are already the right mechanism: they are plain files that iTerm2 loads by itself, and none of the theme distributions ships them ([§ Theme distributions](#theme-distributions)). For the parent profile and app settings, use one of two methods iTerm2 supports. One is iTerm2's own import method: point `PrefsCustomFolder` at a staged plist, relaunch, and clear the keys ([`ImportExport.swift#L903-L928`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ImportExport.swift#L903-L928)). The other: quit iTerm2, then `defaults import` or `defaults write`. Neither has been tested here. |
| **Backup and restore** | Build | chezmoi says "chezmoi is not a backup system" ([#4194](https://github.com/twpayne/chezmoi/issues/4194)). Mackup's restore deletes the existing file without keeping a copy ([`application.py`](https://github.com/lra/mackup/blob/master/src/mackup/application.py)). Nix rollbacks do not undo `defaults write` (inferred from [`defaults-write.nix`](https://github.com/nix-darwin/nix-darwin/blob/master/modules/system/defaults-write.nix) and [#1754](https://github.com/nix-darwin/nix-darwin/issues/1754)). Copy three things. Timestamped backup folders with a restore menu ([Gentleman.Dots](https://github.com/Gentleman-Programming/Gentleman.Dots/blob/main/docs/tui-installer.md)). A backup that is deleted when it equals the new file, and otherwise shown as a diff ([`omarchy-refresh-config`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-refresh-config)). iTerm2's own Settings Export (`.itermexport`) as an extra fallback a person can make by hand ([`ImportExport.swift`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ImportExport.swift)). |
| **Theme preview** | Build (small) | Two methods change nothing that needs undoing. Before install, draw a sample screen with 24-bit colors, as [iTerm2-Color-Schemes `preview_theme`](https://github.com/mbadolato/iTerm2-Color-Schemes/tree/master/tools/preview_theme) and [Gogh's swatch strip](https://github.com/Gogh-Co/Gogh/blob/master/apply-colors.sh) do. `hexswatch` already uses this method. After install, switch the session with `OSC 1337;SetProfile=<theme>` and switch back on exit, as [`it2profile`](https://github.com/gnachman/iTerm2-shell-integration/blob/master/utilities/it2profile) does. The Python API (`LocalWriteOnlyProfile`) also works, but it needs the API server and the Python runtime ([`profile.py`](https://github.com/gnachman/iTerm2/blob/v3.7.7/api/library/python/iterm2/iterm2/profile.py)). |
| **Settings reference** | Build; generate the skeleton | No project documents each iTerm2 setting with its key, its meaning and a reason to change it, and iTerm2's own docs give UI labels, not keys. Take the page format from [macos-defaults.com](https://github.com/yannbertrand/macos-defaults/blob/main/docs/contributing.md) (description, type, values, set/read/reset commands, where the switch is, versions tested) and add a "Why this repo changes it" field. Generate keys, defaults and descriptions from iTerm2's source at a tag ([`iTermAdvancedSettingsModel.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermAdvancedSettingsModel.m) has a description for each advanced setting). Render the reference from the baseline itself so it cannot drift, as [LazyVim's docs build](https://github.com/LazyVim/lazyvim.github.io/blob/main/lua/build.lua) does. |
| **Agent install** | Build | Precedents: Omarchy ships an end-user agent skill that says where an agent may write, and links it into each agent's skills folder ([`SKILL.md`](https://github.com/omacom/omarchy/blob/quattro/default/agents/skills/omarchy/SKILL.md), [`omarchy-provision-user#L84-L96`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-provision-user#L84-L96)). Gentleman.Dots has `--non-interactive`, `--dry-run` and `--test` (temporary home) flags ([tui-installer.md](https://github.com/Gentleman-Programming/Gentleman.Dots/blob/main/docs/tui-installer.md)). mise documents that agents run non-interactive shells, so setup inside an interactive guard never runs ([docs/agents.md](https://github.com/jdx/mise/blob/main/docs/agents.md)). No dotfiles or terminal-theme project with an `llms.txt` or a "paste this into your agent" install section was found. |

The one adoption worth a second look is **chezmoi, for the optional shell and prompt files only** (single binary, templates, `init --apply`). `install.sh` already links those files and backs them up, so adopting it adds a dependency for little gain. **Recommendation: do not adopt.**

### 2. Patterns that recur and fit

1. **The product owns its defaults; the person owns a thin layer on top.**
   - Omarchy keeps its files in `/usr/share/omarchy` and the person's in `~/.config` ([manual/31-dotfiles.md](https://github.com/omacom/omarchy/blob/quattro/manual/31-dotfiles.md)). LazyVim loads its plugin specs before the person's ([starter `lazy.lua`](https://github.com/LazyVim/starter/blob/main/lua/config/lazy.lua)). Omakub's `~/.bashrc` is one `source` line ([configs/bashrc](https://github.com/omacom/omakub/blob/master/configs/bashrc)).
   - Here: the baseline is the parent profile, each theme's Dynamic Profile is the overlay, and a Settings edit is the person's layer, which a pull keeps.
2. **One include point per app, then swap what it points at.**
   - Omarchy's `current/theme/` directory is swapped in place by `mv` under a lock ([`omarchy-theme-set#L414-L490`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-theme-set#L414-L490)). kitty uses `current-theme.conf` ([themes.rst](https://github.com/kovidgoyal/kitty/blob/master/docs/kittens/themes.rst)).
   - For iTerm2 that point is the Dynamic Profiles folder, which the repo already uses.
3. **One palette source, generated outputs, and a check that fails on drift.**
   - whiskers `--check` re-renders the outputs and fails CI when they differ ([check-mode](https://github.com/catppuccin/whiskers/blob/main/docs/src/content/docs/concepts/check-mode.mdx)). Tokyo Night generates every format from one palette in [`extra/init.lua`](https://github.com/folke/tokyonight.nvim/blob/main/lua/tokyonight/extra/init.lua).
   - `palette.json`, `build.py` and `sync.sh status` already work this way. Keep writing `"Color Space": "sRGB"`, as Catppuccin's [`build.ts`](https://github.com/catppuccin/iterm/blob/main/build.ts) does.
4. **Back up each file with a timestamp before overwriting it, show a diff, and offer a restore.**
   - [`omarchy-refresh-config`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-refresh-config) keeps a `.bak.<epoch>` copy, drops it if nothing changed, and prints the diff. dotbot names backups `.dotbot-backup.{timestamp}` ([README](https://github.com/anishathalye/dotbot/blob/master/README.md)). home-manager refuses to overwrite an existing backup ([dotfiles.md](https://github.com/nix-community/home-manager/blob/master/docs/manual/usage/dotfiles.md)). Gentleman.Dots has a "Restore from Backup" menu.
5. **Non-interactive, dry-run and test modes.**
   - Gentleman.Dots has `--non-interactive`, `--dry-run` and `--test`. Gogh's [NON_INTERACTIVE.md](https://github.com/Gogh-Co/Gogh/blob/master/docs/NON_INTERACTIVE.md) and `GOGH_DRY_RUN`, and chezmoi's `--promptString` ([setup.md](https://github.com/twpayne/chezmoi/blob/master/assets/chezmoi.io/docs/user-guide/setup.md)), do the same.
   - One set of flags serves agents, CI and careful people. The test suite already runs on a temporary `HOME`.
6. **A preview that changes nothing, then a live preview that restores.**
   - iTerm2-Color-Schemes' `preview_theme` draws without touching the palette. theme.sh reads the current palette with OSC 4/10/11 queries and restores it on Ctrl-C ([`theme.sh`](https://github.com/lemnos/theme.sh/blob/master/bin/theme.sh)). `it2profile -r` returns to the starting profile.
7. **One page per setting, and documentation generated from the shipped defaults.**
   - macos-defaults gives each key its own page ([sample page](https://github.com/yannbertrand/macos-defaults/blob/main/docs/dock/autohide.md)). LazyVim renders its default files, comments included, into its docs.
   - Restoring a key means `defaults delete`, not writing the old value back (macos-defaults).
8. **A read-only doctor.**
   - pedroagribeiro/omamac: "a diagnostic that fixes what it inspects can never tell you something was wrong" ([README](https://github.com/pedroagribeiro/omamac/blob/main/README.md)). `./sync.sh status` already works this way.
9. **Add, don't replace.**
   - Gogh adds a new GNOME profile and skips one whose name already exists ([`apply-colors.sh`](https://github.com/Gogh-Co/Gogh/blob/master/apply-colors.sh)).
   - Weigh this against "replace the profiles in any Mac's iTerm2" (see the open questions).
10. **Record migrations one by one.**
    - Omarchy writes a marker file per migration and lists the pending ones ([`omarchy-migrate`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-migrate)). Omakub compared timestamps instead ([migrate.sh](https://github.com/omacom/omakub/blob/master/bin/omakub-sub/migrate.sh)). LazyVim versions its state file and migrates it step by step ([`json.lua`](https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/util/json.lua)).

### 3. Mistakes and complaints that recur

- **Symlinking anything in `~/Library/Preferences`.**
  - Mackup's README: "link mode will BREAK YOUR PREFERENCES. macOS doesn't support symlinked preferences anymore" ([README](https://github.com/lra/mackup/blob/master/README.md#link-mode); [#1924](https://github.com/lra/mackup/issues/1924), [#2035](https://github.com/lra/mackup/issues/2035)).
  - iTerm2 replaces a symlinked plist with a regular file ([GitLab #10518](https://gitlab.com/gnachman/iterm2/-/issues/10518)) or ignores it ([#7921](https://gitlab.com/gnachman/iterm2/-/issues/7921)).
  - The repo already copies live profiles instead of linking them. Keep that for the plist too.
- **Managing the whole iTerm2 plist as one file.**
  - It churns: chezmoi's maintainer calls iTerm2 "one of those naughty programs that modifies its own configuration files" ([#3650](https://github.com/twpayne/chezmoi/issues/3650); also [#2162](https://github.com/twpayne/chezmoi/issues/2162), [#4920](https://github.com/twpayne/chezmoi/issues/4920)).
  - Window frames made a git-kept custom folder conflict ([GitLab #9122](https://gitlab.com/gnachman/iterm2/-/issues/9122)).
  - Capture an allow-list of keys instead.
- **Writing preferences while iTerm2 runs.**
  - The custom folder is read only at launch, so changes made later are overwritten ([GitLab #10374](https://gitlab.com/gnachman/iterm2/-/issues/10374), open; load code at [`iTermRemotePreferences.m#L1553-L1658`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m#L1553-L1658)).
  - iTerm2-Color-Schemes' [`import-scheme.sh`](https://github.com/mbadolato/iTerm2-Color-Schemes/blob/master/tools/import-scheme.sh) edits the live plist with PlistBuddy, never checks whether iTerm2 is running, and asks for a restart.
  - `install.sh` here also runs `defaults write com.googlecode.iterm2 …` without checking whether iTerm2 runs (its lines 175-178). Whether a running iTerm2 later overwrites those keys was not tested (unverified).
- **Overwriting without a backup, or keeping one backup that the next run overwrites.**
  - Omakub moves `~/.bashrc` to a single `.bashrc.bak` ([a-shell.sh](https://github.com/omacom/omakub/blob/master/install/terminal/a-shell.sh)).
  - The official omamac warns that it "will overwrite any existing configurations" ([README](https://github.com/omacom/omamac/blob/master/README.md)).
  - Mackup's restore deletes the existing file first.
  - Gentleman.Dots overwrote `~/.config/fish` and `~/.oh-my-zsh` ([#196](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/196), [#187](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/187)).
  - `install.sh` here moves an existing file to a fixed `<file>.pre-terminal` (line 65), so a second backup of the same file would replace the first (inferred from the code; not tested).
- **No whole uninstall, or nothing that says what was written.**
  - Omakub: [#26](https://github.com/omacom/omakub/issues/26) ("you have wasted my whole morning"), [#283](https://github.com/omacom/omakub/issues/283).
  - Gogh: [#389](https://github.com/Gogh-Co/Gogh/issues/389).
- **A reset placed where people expect an update, with no confirmation.** Omarchy's menu item "silently resets user configs without confirmation" ([#18132](https://github.com/omacom/omarchy/issues/18132), open).
- **Settings that are only ever written.**
  - nix-darwin never deletes a key that leaves the config ([#1754](https://github.com/nix-darwin/nix-darwin/issues/1754)).
  - Settings may not take effect until the app restarts or the person logs out ([#658](https://github.com/nix-darwin/nix-darwin/issues/658)).
  - The baseline must be able to say "remove this key", and the installer must say when a restart is needed.
- **A defaults value that replaces a list instead of merging into it.** A LazyVim default dropped a person's linters ([#7248](https://github.com/LazyVim/LazyVim/issues/7248)). iTerm2 does the same with compound keys such as `Triggers` and `Keyboard Map`: a child's value replaces the parent's whole value ([earlier note, §2](../20261111_0916-default-profile-inheritance-and-font-size/README.md#2-limits-and-gotchas)).
- **Importing a preset does not apply it.**
  - Users import Dracula and nothing changes ([dracula/iterm #3](https://github.com/dracula/iterm/issues/3), [#7](https://github.com/dracula/iterm/issues/7)).
  - With "Use different colors for light and dark mode" on, a preset fills one mode only ([catppuccin/iterm #23](https://github.com/catppuccin/iterm/issues/23), [#27](https://github.com/catppuccin/iterm/issues/27)).
  - Dynamic Profiles that write the `(Light)`, `(Dark)` and unsuffixed keys avoid both. A user's workaround in [tinted-terminal #14](https://github.com/tinted-theming/tinted-terminal/issues/14) (open) does exactly this, which is this repo's design.
- **Hand-kept ports drift from their source.**
  - Dracula's iTerm2 preset has background `#1E1F29`, ANSI 0 `#000000` and ANSI 8 `#555555` (read from [`Dracula.itermcolors`](https://github.com/dracula/iterm/blob/master/Dracula.itermcolors)). The [spec](https://draculatheme.com/spec) says `#282A36`, `#21222C` and `#6272A4`.
  - Also [catppuccin/iterm #28](https://github.com/catppuccin/iterm/issues/28) and [tokyonight #37](https://github.com/folke/tokyonight.nvim/issues/37).
- **An app that rewrites its config whole from memory and drops outside edits.**
  - Omarchy's `shell.json` ([#10885](https://github.com/omacom/omarchy/issues/10885)).
  - iTerm2's Rewritable write-back re-serializes the whole Dynamic Profile and drops every key equal to the parent's ([`iTermDynamicProfileManager.m#L787-L893`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/Profiles/iTermDynamicProfileManager.m#L787-L893)). A pull must normalize the file.
- **A restore that does not match migration state.** Omarchy's snapshot rollback silently undid migrations whose markers live outside the snapshot ([#9828](https://github.com/omacom/omarchy/issues/9828)). A restore here must also restore the record of which baseline was installed.

### 4. Read these first

1. **iTerm2's own preference loading, saving and import** (about one hour).
   - [`iTermRemotePreferences.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m): the syncable-key rule (L221-L248), the launch-time load that replaces local keys (L1553-L1658), and the quit prompts (L1768-L1810).
   - [`ImportExport.swift#L903-L928`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ImportExport.swift#L903-L928): how iTerm2 itself replaces all settings by staging a plist and relaunching.
   - These two files decide how capture, install and restore can work.
2. **Omarchy**, the most complete model of defaults plus overlay, theme switching, backups and agent docs.
   - [`bin/omarchy-theme-set`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-theme-set): staging, overlay, the trust denylist, the atomic swap, hooks.
   - [`bin/omarchy-refresh-config`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-refresh-config): backup, drop the backup if nothing changed, diff.
   - [`manual/31-dotfiles.md`](https://github.com/omacom/omarchy/blob/quattro/manual/31-dotfiles.md): who owns which file.
   - [`default/agents/skills/omarchy/SKILL.md`](https://github.com/omacom/omarchy/blob/quattro/default/agents/skills/omarchy/SKILL.md): the end-user agent skill.
3. **Mackup and chezmoi on iTerm2**, what not to do and why.
   - [Mackup README, Link mode](https://github.com/lra/mackup/blob/master/README.md#link-mode), [`iterm2.cfg`](https://github.com/lra/mackup/blob/master/src/mackup/applications/iterm2.cfg), and `copy_files_from_mackup_folder` in [`application.py`](https://github.com/lra/mackup/blob/master/src/mackup/application.py).
   - [chezmoi #3650](https://github.com/twpayne/chezmoi/issues/3650) and [#4920](https://github.com/twpayne/chezmoi/issues/4920).
4. **macos-defaults.com**, the model for the settings reference and the capture diff.
   - [`docs/contributing.md`](https://github.com/yannbertrand/macos-defaults/blob/main/docs/contributing.md) (page rules, including "All infos must be unopionated", sic).
   - One [sample page](https://github.com/yannbertrand/macos-defaults/blob/main/docs/dock/autohide.md).
   - [`diff.sh`](https://github.com/yannbertrand/macos-defaults/blob/main/diff.sh).
5. **Gentleman.Dots and iTerm2-Color-Schemes' preview**, the installer side.
   - [`docs/tui-installer.md`](https://github.com/Gentleman-Programming/Gentleman.Dots/blob/main/docs/tui-installer.md): timestamped backups, the restore menu, non-interactive, dry-run and test modes.
   - Its issues [#195](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/195) and [#196](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/196): what still went wrong.
   - iTerm2-Color-Schemes' [`tools/preview_theme/`](https://github.com/mbadolato/iTerm2-Color-Schemes/tree/master/tools/preview_theme): a preview that never touches the terminal's palette.

## Comparison

Activity checked 2026-11-11. "Push" is the repo's last push date, and "Release" the latest GitHub release. Projects marked `archived` or retired are listed for their design only.

| Project | Group | Manages | Applies by | Captures? | Backup / restore / uninstall | Preview | Explains settings? | Licence | Push / Release |
|---|---|---|---|---|---|---|---|---|---|
| [Omarchy](https://github.com/omacom/omarchy) | installer | Arch + Hyprland desktop, ~20 apps' themes | package files, templates rendered from `colors.toml`, swap of `current/theme` | no | `.bak.<epoch>` + diff per file; btrfs snapshots; reinstall configs | `preview.png` per theme in switcher | key-file table (what, not why); commented samples | MIT | 2026-11-11 / v4.5.0 (2026-11-05) |
| [Omakub](https://github.com/omacom/omakub) | installer | Ubuntu desktop | `cp` per-app theme files, `sed` | no | single `.bak`; per-app uninstall only | none (gum list) | no | MIT (README; no licence file) | archived; v1.5.0 (2025-11-09) |
| [omamac (official)](https://github.com/omacom/omamac) | installer | macOS apps, zsh, `defaults` | curl \| bash, overwrite | no | none ("will overwrite") | none | one-line comments | none found | archived; 2026-05-02 |
| [yatish27/omakos](https://github.com/yatish27/omakos) | installer | macOS apps, zsh, `defaults` | curl \| bash, diff + ask per file | no | asks, no backup of overwritten file | none | short reason comments | MIT | 2026-11-01 / none |
| [LazyVim](https://github.com/LazyVim/LazyVim) | distribution | Neovim | plugin plus user overrides | no | backup is a documented manual step | colorscheme option | docs rendered from default files | Apache-2.0 | 2026-11-08 / v16.0.2 |
| [Gentleman.Dots](https://github.com/Gentleman-Programming/Gentleman.Dots) | TUI installer | shell, terminal, WM, nvim | Go TUI copies configs | no | timestamped backup dir + restore menu | Learn Mode text | per tool, not per setting | Apache-2.0 | 2026-11-10 / v2.12.2 |
| [chezmoi](https://github.com/twpayne/chezmoi) | dotfiles | files in `$HOME` | copy (or symlink), templates, scripts | `add`, `re-add` (whole file) | none ("not a backup system"); `purge` | n/a | no | MIT | 2026-11-10 / v2.74.1 |
| [Mackup](https://github.com/lra/mackup) | dotfiles | app prefs, iTerm2 included | copy mode (link mode breaks macOS prefs) | whole plist + DynamicProfiles | restore deletes target, no backup | n/a | no | GPL-3.0 | 2026-11-10 / 0.11.3 |
| [dotbot](https://github.com/anishathalye/dotbot) | dotfiles | files | symlink | no | `backup: true` → `.dotbot-backup.{timestamp}` | n/a | no | MIT | 2026-10-31 / v1.24.0 |
| [yadm](https://github.com/yadm-dev/yadm) | dotfiles | files | bare git repo on `$HOME`, alternates | `yadm add` | leaves conflicts unmodified | n/a | no | GPL-3.0 | 2026-04-13 / tag 3.5.0 |
| [rcm](https://github.com/thoughtbot/rcm) | dotfiles | files | symlink or copy | `mkrc` | prompt; `rcdn` | n/a | no | BSD-3-Clause | 2025-05-23 / v1.3.6 (2022) |
| [GNU Stow](https://github.com/aspiers/stow) (mirror) | dotfiles | files | symlink farm | `--adopt` | conflict stops run; `-D` | n/a | no | GPL-3.0 | 2026-11-05 / tag v2.4.1 |
| [nix-darwin](https://github.com/nix-darwin/nix-darwin) + [home-manager](https://github.com/nix-community/home-manager) | declarative | macOS `defaults`, files | activation: `defaults write` / `defaults import` | no | generations (do not undo defaults); `-b ext` backups | n/a | typed option docs | MIT | 2026-10-31 / 2026-11-10; branches |
| [macos-defaults](https://github.com/yannbertrand/macos-defaults) | defaults docs | documents macOS keys | n/a | `diff.sh` before/after | reset = `defaults delete` | screenshots per value | **yes, one page per key** (neutral, no "why") | MIT | 2026-11-11 / none |
| [mathiasbynens `.macos`](https://github.com/mathiasbynens/dotfiles/blob/main/.macos) | defaults script | macOS + iTerm2 keys | `defaults write`, then `killall` | no | none | n/a | one comment per line | MIT | 2024-08-05 (`.macos` 2020) |
| [iTerm2-Color-Schemes](https://github.com/mbadolato/iTerm2-Color-Schemes) | themes | ~37 formats from YAML | `.itermcolors`; PlistBuddy import script | n/a | none | PNGs, truecolor TUI, OSC preview | no | MIT file, per-scheme `licenses.yml` | 2026-11-11 / release-20261109 |
| [Catppuccin](https://github.com/catppuccin/catppuccin) ([iterm](https://github.com/catppuccin/iterm), [palette](https://github.com/catppuccin/palette), [whiskers](https://github.com/catppuccin/whiskers)) | themes | 300+ ports | `.itermcolors`, manual import | n/a | none | catwalk composite image | style guide (roles) | MIT | iterm 2025-04-30; whiskers v2.9.0 |
| [Dracula](https://github.com/dracula/iterm) | themes | ~400 hand-made ports | `.itermcolors`, manual import | n/a | none | screenshot | spec with 4.5:1 rule | MIT | 2023-08-30 / none |
| [Tokyo Night](https://github.com/folke/tokyonight.nvim) | themes | ~48 extras from Lua palette | generated `.itermcolors` | n/a | none | screenshots | no | Apache-2.0 | 2026-03-24 / v4.14.1 |
| [tinted-theming](https://github.com/tinted-theming/home) ([tinty](https://github.com/tinted-theming/tinty), [tinted-terminal](https://github.com/tinted-theming/tinted-terminal), [tinted-shell](https://github.com/tinted-theming/tinted-shell)) | themes + manager | base16/24 to many apps | `.itermcolors`, AppleScript, escape codes; `tinty apply` + hooks | n/a | none | `tinty gallery` | config reference table | MIT; tinty GPL-3.0 | tinty 2026-11-10 / v0.35.0 |
| [Gogh](https://github.com/Gogh-Co/Gogh) | themes + installer | many terminals | curl \| bash picker; iTerm2: `open` a temp `.itermcolors` | n/a | none (#389) | 24-bit swatch strip, `GOGH_DRY_RUN` | WCAG report | MIT or Apache-2.0 (file); API NOASSERTION | 2026-10-23 / v1251 |
| [theme.sh](https://github.com/lemnos/theme.sh) | theme switcher | terminal palette | OSC escape codes | reads current palette (`-p`) | restores last theme on Ctrl-C | fzf live preview | no | NOASSERTION | 2024-03-11 |
| [iTerm2 itself](https://github.com/gnachman/iTerm2) | app | plist, Dynamic Profiles, custom folder | launch-time load; Dynamic Profiles watcher | Settings Export, profile JSON export | `.itermexport` import relaunches | `SetProfile`, `SetColors`, Python API | docs by UI label only | GPL-2.0 | 2026-11-11 / tag v3.7.7 |
| [ssh2iterm2](https://github.com/arnested/ssh2iterm2) | iTerm2 tool | Dynamic Profiles from `~/.ssh/config` | one generated JSON file | n/a | regenerates | n/a | no | MIT | 2026-11-10 (dependabot) |

## Per-project notes

### Opinionated installers

**Omarchy** ([omacom/omarchy](https://github.com/omacom/omarchy); `basecamp/omarchy` redirects there). An Arch Linux and Hyprland distribution from Basecamp. It is installed from an ISO and updated as pacman packages on four channels ([manual/30-updates.md](https://github.com/omacom/omarchy/blob/quattro/manual/30-updates.md)).

- **Ownership:** Omarchy's files live in `/usr/share/omarchy`; the person's live in `~/.config`, and "`~/.bashrc` will not be overwritten on updates" ([manual/31-dotfiles.md](https://github.com/omacom/omarchy/blob/quattro/manual/31-dotfiles.md)).
- **What a theme is:** a folder whose core is `colors.toml`. Templates in [`default/themed/`](https://github.com/omacom/omarchy/tree/quattro/default/themed) are rendered from it for alacritty, ghostty, kitty, btop, neovim, vscode and a Claude Code `claude.json`, among others. A template the person puts in `~/.config/omarchy/themed/` wins ([docs/theming.md](https://github.com/omacom/omarchy/blob/quattro/docs/theming.md)).
- **How apps follow it:** each app config includes `~/.local/state/omarchy/current/theme/<app>` once ([alacritty.toml](https://github.com/omacom/omarchy/blob/quattro/config/alacritty/alacritty.toml)).
- **Switching:** `omarchy-theme-set` builds a `next-theme` staging folder, overlays the person's theme folder, renders the templates, then swaps the folder in with `mv` under `flock` and runs hooks from `~/.config/omarchy/hooks/theme-set.d/` ([L414-L490](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-theme-set#L414-L490)).
- **Themes from git repos** lose every file that could run code; those files are regenerated from `colors.toml` ([L35](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-theme-set#L35)).
- **Preview:** a `preview.png` per theme, shown in the switcher ([manual/06-themes.md](https://github.com/omacom/omarchy/blob/quattro/manual/06-themes.md)).
- **Backup:** `omarchy-refresh-config` copies the person's file to `.bak.<epoch>`, copies the default over it, deletes the backup if the two are the same, and otherwise prints a diff (read for this note).
- **Migrations:** a marker file per migration, and `--pending` lists the ones not yet run ([`omarchy-migrate`](https://github.com/omacom/omarchy/blob/quattro/bin/omarchy-migrate)).
- **Machine values:** git identity is left out of the install on purpose and set later with `omarchy setup git` ([manual/51-unattended-installs.md](https://github.com/omacom/omarchy/blob/quattro/manual/51-unattended-installs.md)).
- **For agents:** an end-user skill whose rule is to read `/usr/share/omarchy` and edit only `~/.config`, linked into `~/.claude/skills`, `~/.codex/skills` and others. Every command carries `# omarchy:summary/args/examples` header lines, so the CLI describes itself ([command-metadata.md](https://github.com/omacom/omarchy/blob/quattro/agents/skills/command-metadata.md)).
- **Complaints:** [#1331](https://github.com/omacom/omarchy/issues/1331) (configs overwritten), [#2794](https://github.com/omacom/omarchy/issues/2794) (an update broke customized configs), [#18132](https://github.com/omacom/omarchy/issues/18132), [#10885](https://github.com/omacom/omarchy/issues/10885), [#9828](https://github.com/omacom/omarchy/issues/9828).

**Omakub** ([omacom/omakub](https://github.com/omacom/omakub)). Archived; its description reads "Retired — the story lives at omarchy.org/omakub". Useful as the simpler predecessor.

- **Install:** [`boot.sh`](https://github.com/omacom/omakub/blob/master/boot.sh) clones into `~/.local/share/omakub` after `rm -rf`, checks out `stable`, and runs [`install.sh`](https://github.com/omacom/omakub/blob/master/install.sh), which asks every question first with `gum choose` and `gum input`.
- **Theme switch:** `cp` of each app's theme file plus `sed` into the app configs, with no preview ([theme.sh](https://github.com/omacom/omakub/blob/master/bin/omakub-sub/theme.sh)).
- **Backup and uninstall:** one `.bak` per file; uninstall per app only.

**macOS counterparts.**

- [omacom/omamac](https://github.com/omacom/omamac): official, archived, no licence file. It overwrites `.zshrc` and the Neovim config with no backup, and its `defaults write` lines carry one-line comments ([`install/mac.sh`](https://github.com/omacom/omamac/blob/master/install/mac.sh)).
- [yatish27/omakos](https://github.com/yatish27/omakos): MIT, active, 149 stars. It runs idempotently and, for each config, shows a diff and asks "Would you like to override it?" ([`scripts/utils.sh#L163-L204`](https://github.com/yatish27/omakos/blob/main/scripts/utils.sh#L163-L204)), but keeps no copy of what it replaces. Its `defaults` lines give short reasons.
- [pedroagribeiro/omamac](https://github.com/pedroagribeiro/omamac): one author, 0 stars, last push 2026-09-04. Unproven, but its README states clear rules:
  - lines the person's own files need are theirs, and omamac "does not own them and will not edit them";
  - "Off means stop writing, not undo";
  - `doctor` is read-only;
  - `--uninstall` "tells you what is left".
- None of them touches iTerm2 profiles.

**LazyVim** ([LazyVim/LazyVim](https://github.com/LazyVim/LazyVim), [starter](https://github.com/LazyVim/starter)). The model for "a distribution plus the person's overrides".

- **Install:** backing up `~/.config/nvim` is the first documented step ([installation.md](https://github.com/LazyVim/lazyvim.github.io/blob/main/docs/installation.md)). The person then clones the starter and deletes its `.git`, so they own their repo.
- **Layering:** the distribution updates as a plugin and loads before the person's specs, and any default group can be switched off (`defaults = { keymaps = false }`) ([general.md](https://github.com/LazyVim/lazyvim.github.io/blob/main/docs/configuration/general.md)).
- **State and news:** `lazyvim.json` carries a version and a step-by-step `migrate()`; `NEWS.md` is shown when it changes.
- **Docs:** [`build.lua`](https://github.com/LazyVim/lazyvim.github.io/blob/main/lua/build.lua) copies the real default files, comments included, into the docs between markers.

### Installers with a picker, a preview or an agent path

**Gentleman.Dots** ([repo](https://github.com/Gentleman-Programming/Gentleman.Dots)). A Go TUI installer (Bubbletea), shipped through a Homebrew tap or a binary.

- **Backup and restore:** it finds existing configs from a table of paths, saves them in `~/.gentleman-backup-<timestamp>/`, and offers "Restore from Backup".
- **Modes:** `--dry-run`, `--test` (temporary directory), and `--non-interactive` with one flag per component and `--backup=true|false` ([tui-installer.md](https://github.com/Gentleman-Programming/Gentleman.Dots/blob/main/docs/tui-installer.md)).
- **Learn Mode** explains each tool.
- **Complaints:** a file outside the backup table was overwritten with no copy ([#196](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/196)); the backup aborts on a socket ([#195](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/195)); a request for a `.zshrc.d/` extension point ([#206](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/206)); another tool's config was clobbered ([#151](https://github.com/Gentleman-Programming/Gentleman.Dots/issues/151)).

**kitty `kitten themes`** ([themes.rst](https://github.com/kovidgoyal/kitty/blob/master/docs/kittens/themes.rst)).

- A picker with live previews. Applying a theme writes `current-theme.conf`, adds one include to `kitty.conf`, comments out the colors it replaces, and reloads kitty.
- It keeps separate light, dark and no-preference files.
- The docs advise putting the person's own color overrides in a file included after it, which is a baseline-and-overlay model.

**Ghostty `+list-themes`** shows a TUI preview on a TTY and a plain list otherwise ([`list_themes.zig`](https://github.com/ghostty-org/ghostty/blob/main/src/cli/list_themes.zig)).

**mise** ([docs/agents.md](https://github.com/jdx/mise/blob/main/docs/agents.md), [`llms.txt`](https://github.com/jdx/mise/blob/main/docs/public/llms.txt)).

- Not a dotfiles tool, but the clearest agent-facing install docs found. `llms.txt` is generated from the docs and has a test.
- The agents page explains that agents run non-interactive shells, so `activate` lines in `.bashrc` never run, and gives a tested Claude Code `SessionStart` hook.
- That matters here: `bash/bashrc` puts prompt and integration work below its interactive guard.

**Agent-facing precedents in dotfiles and theme projects:** only Omarchy's skill and Gentleman.Dots' contributor skills plus non-interactive flags. No `llms.txt` and no "paste this prompt" install section was found in a primary source.

### Dotfiles managers and `defaults` tooling

**Mackup** ([lra/mackup](https://github.com/lra/mackup)). The most direct "capture app preferences" tool.

- **For iTerm2** it lists the whole `Library/Preferences/com.googlecode.iterm2.plist` and an XDG path, `iterm2/AppSupport/DynamicProfiles` ([`iterm2.cfg`](https://github.com/lra/mackup/blob/master/src/mackup/applications/iterm2.cfg)). Whether iTerm2 reads that XDG path was not checked (unverified).
- **Copy mode** (`backup`/`restore`) was added in [PR #2085](https://github.com/lra/mackup/pull/2085), after link mode lost people's preferences on macOS 14 ([#1924](https://github.com/lra/mackup/issues/1924), [#2035](https://github.com/lra/mackup/issues/2035)).
- **Restore** asks per file, then deletes and copies, with no backup.
- **cfprefsd:** the code does nothing about the preferences cache; a 2018 comment advises `defaults read <domain>` after a copy ([#988](https://github.com/lra/mackup/issues/988); unverified as macOS behavior).
- **Open:** [#2057](https://github.com/lra/mackup/issues/2057), a crash restoring the DynamicProfiles folder.
- **Verdict:** wrong granularity for capture (the whole plist, no key choice), no safe restore. Do not adopt.

**chezmoi** ([twpayne/chezmoi](https://github.com/twpayne/chezmoi)). A Go single binary that writes real files from a git source.

- **Bootstrap:** `sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply <user>`.
- **Apply:** `apply` prompts when a file changed since chezmoi last wrote it.
- **Partial files:** `modify_` scripts can edit part of a file, but its helpers handle JSON, TOML and YAML, not plist ([docs](https://github.com/twpayne/chezmoi/blob/master/assets/chezmoi.io/docs/user-guide/manage-different-types-of-file.md#manage-part-but-not-all-of-a-file)).
- **macOS defaults:** the maintainer recommends `run_onchange_` scripts of `defaults write` lines ([#3369](https://github.com/twpayne/chezmoi/issues/3369)).
- **Secrets and machine values:** templates and more than 15 password managers.
- **Backups:** none ([#4194](https://github.com/twpayne/chezmoi/issues/4194)).
- **iTerm2:** the plist always shows as changed ([#3650](https://github.com/twpayne/chezmoi/issues/3650)); a request to compare plists by content was closed ([#4920](https://github.com/twpayne/chezmoi/issues/4920)).

**dotbot, yadm, rcm, GNU Stow.** Symlink managers.

- Only dotbot backs up (`backup: true`, timestamped), and only Stow stops on any conflict ([stow.texi](https://github.com/aspiers/stow/blob/master/doc/stow.texi)).
- yadm alternates (`##os.Darwin`) and rcm `host-`/`tag-` folders handle values that differ by machine.
- rcm's last release is from 2022, and yadm's last commit from 2025-03.
- None suits `~/Library/Preferences`, where symlinks fail.

**nix-darwin and home-manager.**

- **nix-darwin:** `system.defaults.*` and `CustomUserPreferences` apply one `defaults write` per key ([`defaults-write.nix`](https://github.com/nix-darwin/nix-darwin/blob/master/modules/system/defaults-write.nix)). Keys removed from the config stay on the machine ([#1754](https://github.com/nix-darwin/nix-darwin/issues/1754)), and it has no iTerm2 module.
- **home-manager:** `targets.darwin.defaults."com.googlecode.iterm2"` has five typed app settings and no profile options. It applies them with `defaults import` ([`opts-allhosts.nix`](https://github.com/nix-community/home-manager/blob/master/modules/targets/darwin/user-defaults/opts-allhosts.nix), [`default.nix`](https://github.com/nix-community/home-manager/blob/master/modules/targets/darwin/user-defaults/default.nix)).
- **Rollback:** generations; it does not undo values written with `defaults`.
- **Cost:** too heavy (Nix first) to ask another person to install for a theme repo.

**macos-defaults.com** ([yannbertrand/macos-defaults](https://github.com/yannbertrand/macos-defaults)).

- **Pages:** one per key, with description, macOS versions tested, type, each value with a screenshot, set/read/reset commands, and where the switch is in System Settings.
- **Its rules forbid opinion**, so it explains what a value does, never why to choose it ([contributing.md](https://github.com/yannbertrand/macos-defaults/blob/main/docs/contributing.md)).
- **Upkeep:** a [`broken.md`](https://github.com/yannbertrand/macos-defaults/blob/main/broken.md) lists keys that stopped working, and [`diff.sh`](https://github.com/yannbertrand/macos-defaults/blob/main/diff.sh) finds the keys behind a UI switch.
- It has no iTerm2 pages.

**mathiasbynens `.macos`** ([file](https://github.com/mathiasbynens/dotfiles/blob/main/.macos)).

- One comment per `defaults write`, sometimes opinionated: "Don't display the annoying prompt when quitting iTerm" before `PromptOnQuit -bool false`.
- It quits System Preferences first and runs `killall` over the affected apps at the end.
- Last changed 2020.

**Capture and diff utilities.**

- [prefsniff](https://github.com/zcutlip/prefsniff) and [plistwatch](https://github.com/catilac/plistwatch) print `defaults write` lines for live plist changes. Both are MIT; prefsniff's last push was 2024-01.
- [defaults2nix](https://github.com/joshryandavis/defaults2nix) filters dates, state and UUIDs out of `defaults` output.
- [clintmod/macprefs](https://github.com/clintmod/macprefs) copies all of `~/Library/Preferences` and restarts cfprefsd after a restore.

### Theme distributions

The **main finding** for iTerm2: none of these ships Dynamic Profiles; all ship `.itermcolors` presets for manual import. The repo's Dynamic Profiles, with `(Light)`, `(Dark)` and unsuffixed keys, are ahead of every distribution here, and match the workaround a user posted in [tinted-terminal #14](https://github.com/tinted-theming/tinted-terminal/issues/14).

**iTerm2-Color-Schemes** ([mbadolato/iTerm2-Color-Schemes](https://github.com/mbadolato/iTerm2-Color-Schemes)).

- **Build:** YAML or `.itermcolors` sources, rendered by [`tools/gen.py`](https://github.com/mbadolato/iTerm2-Color-Schemes/blob/master/tools/gen.py) (Python and Jinja2) into about 37 formats; each template's file name sets its output folder.
- **Contrast:** the build quietly adjusts colors to a WCAG 1.75:1 floor unless a scheme sets `wcag_adjust: false`. `contrast.py`'s grade-and-fail is clearer for designed themes.
- **Licences:** a licence entry per scheme in [`licenses.yml`](https://github.com/mbadolato/iTerm2-Color-Schemes/blob/master/licenses.yml), checked in CI. It grew out of [#638](https://github.com/mbadolato/iTerm2-Color-Schemes/issues/638).
- **Previews:**
  - PNGs drawn with Pillow ([`screenshot_gen/`](https://github.com/mbadolato/iTerm2-Color-Schemes/tree/master/tools/screenshot_gen));
  - a truecolor preview that leaves the palette alone (`preview_theme`);
  - an OSC 4 preview that does not restore ([`preview-generic.sh`](https://github.com/mbadolato/iTerm2-Color-Schemes/blob/master/tools/preview-generic.sh)).
- **Naming trap:** its "iterm-dynamic-colors" output is escape-code scripts, not Dynamic Profiles.

**Catppuccin.**

- **Palette:** [`palette/scripts/gen_palette.ts`](https://github.com/catppuccin/palette/blob/main/scripts/gen_palette.ts) builds `palette.json`. It derives the 16 ANSI colors from named roles in code: black and white are swapped on the light flavor, and the bright colors are nudged in lightness, chroma and hue.
- **Templates:** whiskers (Rust and Tera) renders one template into many files and has `--check`.
- **iTerm2 port:** a [`build.ts`](https://github.com/catppuccin/iterm/blob/main/build.ts) of about 60 lines writes four presets with an sRGB color space.
- **Port rules:** a hub registry, [`ports.yml`](https://github.com/catppuccin/catppuccin/blob/main/resources/ports.yml); a [style guide](https://github.com/catppuccin/catppuccin/blob/main/docs/style-guide.md) with a Terminals section; and a [port-creation](https://github.com/catppuccin/catppuccin/blob/main/docs/port-creation.md) guide that requires a composite preview from catwalk.

**Dracula.**

- **Spec:** the [spec](https://draculatheme.com/spec) fixes exact values and an ANSI table, and asks for 4.5:1 (WCAG AA).
- **Ports:** hand-made and kept as git submodules in a hub ([dracula/dracula-theme](https://github.com/dracula/dracula-theme)). The iTerm2 port has drifted from the spec (see [§3](#3-mistakes-and-complaints-that-recur)) and was last pushed in 2023.

**Tokyo Night.**

- **Build:** a table of about 48 targets in [`extra/init.lua`](https://github.com/folke/tokyonight.nvim/blob/main/lua/tokyonight/extra/init.lua), each a `generate()` module, run headless through Neovim; the README's table of extras is generated.
- **Drift:** the hand-contributed iTerm2 file had drifted ([#37](https://github.com/folke/tokyonight.nvim/issues/37)) until a generator replaced it.

**tinted-theming (base16).**

- **Spec:** a [builder spec](https://github.com/tinted-theming/home/blob/main/builder.md) with RFC 2119 wording. A scheme YAML carries a `variant`; templates are mustache with a fixed set of variables.
- **[tinty](https://github.com/tinted-theming/tinty/blob/main/README.md):**
  - **Commands:** `sync`, `list`, `apply`, `current`, `init` (re-apply at shell start), `cycle` through named rings, `gallery`.
  - **Hooks** receive the theme as `TINTY_*` variables.
  - **Docs:** a config reference table gives type, required, default and example per field.
- **iTerm2:** live apply goes through AppleScript copied to AutoLaunch, which runs only when iTerm2 starts ([tinted-terminal README](https://github.com/tinted-theming/tinted-terminal/blob/main/README.md#iterm2)). One commenter measured AppleScript colors looking lighter than presets ([#23](https://github.com/tinted-theming/tinted-terminal/issues/23); the color-space cause is unverified).
- **Retiring an output:** a template that prints migration steps ([`iterm2-scripts-migration-notice.mustache`](https://github.com/tinted-theming/tinted-terminal/blob/main/templates/iterm2-scripts-migration-notice.mustache)). This is a kind way to drop an output, which may matter when Windows Terminal leaves the repo.

**Gogh** ([Gogh-Co/Gogh](https://github.com/Gogh-Co/Gogh)).

- **Install:** `curl | bash`, then a numbered picker, with a [non-interactive mode](https://github.com/Gogh-Co/Gogh/blob/master/docs/NON_INTERACTIVE.md).
- **Preview:** a 24-bit swatch strip before anything is applied; `GOGH_DRY_RUN=1` stops there.
- **iTerm2:** it writes a temporary `.itermcolors`, runs `open` on it, then deletes it. That this imports the preset is unverified.
- **GNOME:** it adds profiles and never overwrites one that exists.
- **Contrast:** it publishes a WCAG report ([data/wcag.json](https://github.com/Gogh-Co/Gogh/blob/master/data/wcag.json)).
- **Complaints:** no uninstall ([#389](https://github.com/Gogh-Co/Gogh/issues/389)).

### iTerm2's own mechanisms

**Load settings from a custom folder.**

- **Keys:** `LoadPrefsFromCustomFolder`, `PrefsCustomFolder`, `NoSyncNeverRemindPrefsChangesLostForFile` and its `_selection` mode ([`iTermPreferences.m#L52-L67`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermPreferences.m#L52-L67)).
- **Save modes in 3.7:** a "Save changes" popup with Automatically, Manually and When Quitting, plus a Save Now button ([`iTermPreferences.h#L74-L78`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermPreferences.h#L74-L78)). The [General settings docs](https://iterm2.com/documentation-preferences-general.html) still describe the older single checkbox.
- **Read once, at launch:** iTerm2 deletes every local key that can sync, then copies in the folder's ([L1553-L1658](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m#L1553-L1658)).
- **Keys that never sync:** keys starting with `NS`, `SU`, `NoSync` or `UK` (window frames, updater state, per-machine flags), plus an exempt list ([L221-L248](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m#L221-L248)). Dynamic Profiles are stripped from `New Bookmarks` before comparing.
- **For a capture:** this is iTerm2's own definition of "settings that belong to the person rather than the machine", and the capture's starting point.
- **"Quit first":** for a URL source, iTerm2 tells the person to "first quit iTerm2 and then manually copy ~/Library/Preferences/com.googlecode.iterm2.plist" ([L457-L466](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m#L457-L466)). It is the only primary-source "quit first" statement found. The [FAQ](https://iterm2.com/faq.html) only says to use `defaults`.

**Settings Export and Import (3.7).**

- **Export:** General › Settings writes a `.itermexport` archive holding the syncable user defaults, `~/.iterm2`, Application Support (servers and `Scripts` left out) and scripts ([`ImportExport.swift#L26-L162`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ImportExport.swift#L26-L162), [L440-L488](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ImportExport.swift#L440-L488)).
- **Import:** sets the two custom-folder keys to the staged `UserDefaults.plist`, relaunches, then clears them (read for this note).
- **Profile JSON:** Profiles › Other Actions › Save All Profiles as JSON writes `{"Profiles":[…]}` with every key filled in ([`ProfilePreferencesViewController.m#L891-L1010`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ProfilePreferencesViewController.m#L891-L1010)).
- **Scripting:** whether the export can be scripted was not checked (unverified).

**Dynamic Profiles** ([docs](https://iterm2.com/documentation-dynamic-profiles.html)).

- One malformed file blocks all changes, and files load in alphabetical order.
- Files whose names start with `.` or end in `~` are skipped ([`iTermDynamicProfileManager.m#L321-L381`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/Profiles/iTermDynamicProfileManager.m#L321-L381)).
- The Rewritable write-back is described in the [earlier note](../20261111_0916-default-profile-inheritance-and-font-size/README.md#2-limits-and-gotchas).
- [ssh2iterm2](https://github.com/arnested/ssh2iterm2/blob/master/ssh2iterm2.go) derives stable GUIDs as UUIDv5 from a fixed namespace and a name. That would let the parent be named by GUID too (`Dynamic Profile Parent GUID`), if the repo ever ships its own shared profile.

**Preview mechanisms.**

- **Escape codes** ([escape codes](https://iterm2.com/documentation-escape-codes.html)): `OSC 1337;SetProfile=<name>` and `OSC 1337;SetColors=<key>=[srgb:]RRGGBB` (or `preset=<name>`) change only the current session.
- **Blocking:** a person can block profile changes with the advanced setting `PreventEscapeSequenceFromChangingProfile` ([`iTermAdvancedSettingsModel.m#L435`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermAdvancedSettingsModel.m#L435)).
- **`it2profile`:** `-s`, `-g` (reads `profileName` through `ReportVariable`) and `-r` ([source](https://github.com/gnachman/iTerm2-shell-integration/blob/master/utilities/it2profile)). The [utilities page](https://iterm2.com/documentation-utilities.html) does not list it.
- **Python API:** `LocalWriteOnlyProfile` with `Session.async_set_profile_properties` changes one session and leaves the profile alone ([`session.py`](https://github.com/gnachman/iTerm2/blob/v3.7.7/api/library/python/iterm2/iterm2/session.py)). It needs `EnableAPIServer`, which is off by default.
- **Prompt (inferred):** a `SetProfile` preview changes colors and font but not the prompt, because `bash/bashrc` picks the Starship config from `ITERM_PROFILE` once per shell, and that variable keeps the session's starting profile. A prompt preview would run `STARSHIP_CONFIG=themes/<theme>/starship.toml starship prompt` directly.

**Sources for a generated settings reference** (all at v3.7.7). The "why" text stays hand-written.

- 219 `kPreferenceKey…` app keys with defaults ([`iTermPreferences.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermPreferences.m)).
- 286 `KEY_…` profile keys ([`ITAddressBookMgr.h`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/Profiles/ITAddressBookMgr.h)), with defaults in [`iTermProfilePreferences.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermProfilePreferences.m).
- 525 advanced settings, each with a description, default and section ([`iTermAdvancedSettingsModel.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermAdvancedSettingsModel.m)).
- 93 documented app keys in the Python API's [`preferences.py`](https://github.com/gnachman/iTerm2/blob/v3.7.7/api/library/python/iterm2/iterm2/preferences.py).
- The parent profile's built-in values in [`plists/DefaultBookmark.plist`](https://github.com/gnachman/iTerm2/blob/v3.7.7/plists/DefaultBookmark.plist).
- Renamed keys in [`plists/MigrationMap.plist`](https://github.com/gnachman/iTerm2/blob/v3.7.7/plists/MigrationMap.plist).
- The UI label of a key, from the `defineControl:key:` calls in `sources/Settings/*PreferencesViewController.m` plus the titles in `PreferencePanel.xib`.

The counts were taken by the research pass and not recounted.

**iTerm2 issue tracker** (GitLab).

- [#10518](https://gitlab.com/gnachman/iterm2/-/issues/10518) and [#7921](https://gitlab.com/gnachman/iterm2/-/issues/7921): a symlinked plist.
- [#9122](https://gitlab.com/gnachman/iterm2/-/issues/9122): window state churning a synced folder.
- [#10374](https://gitlab.com/gnachman/iterm2/-/issues/10374) (open): the custom folder is read only at launch.
- [#11158](https://gitlab.com/gnachman/iterm2/-/issues/11158) (open): a synced font preference overwritten.
- [#6437](https://gitlab.com/gnachman/iterm2/-/issues/6437): profiles duplicated from a Dynamic Profile lost on quit.

The resolutions of the closed issues were not readable without a login (unverified).

## Open questions for the owner

1. **How should the baseline reach a running iTerm2?** There are three ways:
   - quit iTerm2 and run `defaults import` or `defaults write`;
   - iTerm2's own stage-and-relaunch through `PrefsCustomFolder`;
   - the Python API's `async_set_preference` (which needs the API server).

   None was tested here. The stage-and-relaunch method replaces *every* key that can sync, not only the baseline's, so it needs a full plist built as current settings plus baseline. A small test on a spare macOS user account would settle it.
2. **What does "replace the profiles" mean for a person's own profiles?** Delete them, keep them, or keep them and only add the themes and set the parent profile? Gogh adds and never replaces. Omarchy resets only on an explicit command and is criticized when it does so silently. Recommendation: keep other profiles unless the person passes an explicit flag, and back up first in every case.
3. **Allow-list or deny-list for the capture?** An allow-list (only the keys the settings reference documents) keeps diffs small and every key explained. A deny-list (iTerm2's syncable rule minus volatile keys) catches settings nobody thought of.
4. **How does the baseline say "this key must be absent"?** nix-darwin never deletes; macos-defaults resets with `defaults delete`. A baseline that can only set values cannot undo a key it once wrote.
5. **Should the parent profile stay the person's "Default", or become a repo-owned profile** named by a stable GUID (UUIDv5, as ssh2iterm2 does)? This is Option A against Option B in the [earlier note](../20261111_0916-default-profile-inheritance-and-font-size/README.md#options-and-recommendation). The capture and approve design differs for each.
6. **Agent install form:**
   - an end-user skill linked into `~/.claude/skills` (Omarchy);
   - an install section in `AGENTS.md`;
   - an `llms.txt` (mise);
   - all of them sharing one set of `--non-interactive`, `--dry-run` and `--yes` flags.

   It also needs deciding what an agent may do without asking: anything that quits iTerm2 or replaces the plist probably needs the person's confirmation.
7. **Backup form:** a repo-made backup (a timestamped `defaults export com.googlecode.iterm2` plus a copy of the theme files, kept outside `DynamicProfiles/`), iTerm2's own `.itermexport`, or both? Also: should `install.sh`'s fixed `.pre-terminal` suffix gain a timestamp?
8. **If the repo becomes installable by others:** do the themes taken from games need source and licence notes per theme, as iTerm2-Color-Schemes' `licenses.yml` does? Only colors were sampled, but the reference images are third-party.
9. **Theme preview at install:**
   - a truecolor mock (works before anything is installed, no restore needed);
   - `SetProfile` (exact, but needs the profiles installed first and can be blocked);
   - both, in that order.

## Unverified points

- That a running iTerm2 overwrites keys set by `defaults write` (the repo's `install.sh` does this today). The cfprefsd caching behavior is general macOS knowledge, not stated by iTerm2.
- That `open <file>.itermcolors` imports a preset (Gogh relies on it).
- Whether iTerm2 supports the OSC 104/110/111 color resets; its escape-code page does not list them.
- Whether `SetProfile` persists into new tabs (the docs say "the session's profile").
- Whether iTerm2 reads Mackup's XDG Dynamic Profiles path.
- Whether `defaults import` merges keys or replaces the whole domain (home-manager depends on it).
- The resolutions of the closed GitLab issues, and the color-space cause in tinted-terminal #23.
- The key counts in iTerm2's source were taken by the research pass and not recounted.

## Sources

Primary sources only; each is linked where it is used above. The main ones:

- **iTerm2** at [v3.7.7](https://github.com/gnachman/iTerm2/tree/v3.7.7):
  - [`iTermRemotePreferences.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermRemotePreferences.m), [`ImportExport.swift`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/ImportExport.swift), [`iTermDynamicProfileManager.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/Profiles/iTermDynamicProfileManager.m), [`iTermPreferences.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermPreferences.m), [`iTermAdvancedSettingsModel.m`](https://github.com/gnachman/iTerm2/blob/v3.7.7/sources/Settings/iTermAdvancedSettingsModel.m);
  - Python API [`profile.py`](https://github.com/gnachman/iTerm2/blob/v3.7.7/api/library/python/iterm2/iterm2/profile.py) and [`session.py`](https://github.com/gnachman/iTerm2/blob/v3.7.7/api/library/python/iterm2/iterm2/session.py);
  - docs: [Dynamic Profiles](https://iterm2.com/documentation-dynamic-profiles.html), [General settings](https://iterm2.com/documentation-preferences-general.html), [escape codes](https://iterm2.com/documentation-escape-codes.html), [utilities](https://iterm2.com/documentation-utilities.html), [FAQ](https://iterm2.com/faq.html);
  - the [GitLab issue tracker](https://gitlab.com/gnachman/iterm2/-/issues).
- **Installers:** [Omarchy](https://github.com/omacom/omarchy), [Omakub](https://github.com/omacom/omakub), [omamac](https://github.com/omacom/omamac), [omakos](https://github.com/yatish27/omakos), [pedroagribeiro/omamac](https://github.com/pedroagribeiro/omamac), [LazyVim](https://github.com/LazyVim/LazyVim) and [its docs](https://github.com/LazyVim/lazyvim.github.io), [Gentleman.Dots](https://github.com/Gentleman-Programming/Gentleman.Dots), [kitty themes](https://github.com/kovidgoyal/kitty/blob/master/docs/kittens/themes.rst), [mise agents](https://github.com/jdx/mise/blob/main/docs/agents.md).
- **Dotfiles managers and `defaults` tooling:** [Mackup](https://github.com/lra/mackup), [chezmoi](https://github.com/twpayne/chezmoi), [dotbot](https://github.com/anishathalye/dotbot), [yadm](https://github.com/yadm-dev/yadm), [rcm](https://github.com/thoughtbot/rcm), [GNU Stow](https://github.com/aspiers/stow), [nix-darwin](https://github.com/nix-darwin/nix-darwin), [home-manager](https://github.com/nix-community/home-manager), [macos-defaults](https://github.com/yannbertrand/macos-defaults), [mathiasbynens/dotfiles](https://github.com/mathiasbynens/dotfiles), [prefsniff](https://github.com/zcutlip/prefsniff), [defaults2nix](https://github.com/joshryandavis/defaults2nix), [clintmod/macprefs](https://github.com/clintmod/macprefs).
- **Themes:** [iTerm2-Color-Schemes](https://github.com/mbadolato/iTerm2-Color-Schemes), [Catppuccin](https://github.com/catppuccin/catppuccin), [Dracula spec](https://draculatheme.com/spec) and [dracula/iterm](https://github.com/dracula/iterm), [Tokyo Night](https://github.com/folke/tokyonight.nvim), [tinted-theming](https://github.com/tinted-theming/home), [Gogh](https://github.com/Gogh-Co/Gogh), [theme.sh](https://github.com/lemnos/theme.sh), [iTerm2 shell-integration utilities](https://github.com/gnachman/iTerm2-shell-integration), [ssh2iterm2](https://github.com/arnested/ssh2iterm2).
- **This repo:** `install.sh` (lines 59-70 for links and `.pre-terminal` backups, 175-178 for `defaults write`), `bash/bashrc`, and the [earlier note](../20261111_0916-default-profile-inheritance-and-font-size/README.md).
