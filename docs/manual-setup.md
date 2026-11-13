# Manual setup

The repo has no installer. This guide gives the setup by hand, in two parts:

- [Copy one part by hand](#copy-one-part-by-hand): for anyone who wants one theme, the fonts, a prompt, the shell files, the Claude Code theme or auto-swatches. No tooling is needed: you copy files and change settings in iTerm2's Settings window.
- [Set up a Mac as the owner does](#set-up-a-mac-as-the-owner-does): every step, in order, as commands or Settings window actions, each with the check that tells you whether it is already done. The owner uses it on a second Mac.

Terms follow [GLOSSARY.md](../GLOSSARY.md): a **theme** is a profile, a palette and a prompt; the **parent profile** is iTerm2's profile named "Default"; a **live profile** is the copy of a theme's profile that iTerm2 loads; the **reference settings** are the owner's parent profile and chosen app settings, kept in [`iterm2/reference/`](../iterm2/reference/).

**iTerm2's own settings are changed in iTerm2's Settings window, never with a command.** iTerm2 keeps its profile list in memory and writes it back over its preferences file, so a command that writes the preferences while iTerm2 runs can be lost or can lose your edits. No command in this repo writes them, and no step below does.

## Copy one part by hand

Each part says what it needs. Take any part on its own.

### A theme

A theme's iTerm2 profile is one file: [`iterm2/<theme>/profile.json`](../iterm2/), where `<theme>` is `sprite`, `node`, `phosphor`, `suramar` or `sakura`.

1. Copy it into iTerm2's Dynamic Profiles folder, under the theme's name:

   ```sh
   mkdir -p ~/Library/Application\ Support/iTerm2/DynamicProfiles
   cp iterm2/node/profile.json ~/Library/Application\ Support/iTerm2/DynamicProfiles/node.json
   ```

   iTerm2 watches that folder and loads the profile at once; it appears in Profiles (NODE here). Keep only profile files in the folder: iTerm2 loads every file in it as a profile.
2. Install [the fonts](#the-fonts), or the theme shows in iTerm2's fallback font.
3. Open a window with the profile: iTerm2 › Profiles › NODE.

**Why it may look different on your Mac.** The file sets the theme's colors, fonts, status bar, triggers and a few window and key settings, and names its parent profile, `"Dynamic Profile Parent Name": "Default"`. iTerm2 takes **every setting the file leaves out** from the profile named "Default" on **your** Mac: cursor shape, scrollback, bell, window size and the rest. Where no profile has that name, the theme inherits nothing and takes iTerm2's built-in values. To match the owner, compare your "Default" with the owner's in the [reference settings](#the-shared-settings).

**Colors only.** Each theme also has `.itermcolors` presets in `iterm2/<theme>/`. Import one in Settings › Profiles › Colors › Color Presets › Import to give any profile of yours the palette (SPRITE has two, Light and Dark).

### The fonts

The themes use Share Tech Mono for text and JetBrains Mono Nerd Font Mono for icons and other non-ASCII characters:

```sh
brew install --cask font-share-tech-mono font-jetbrains-mono-nerd-font
```

### The shared settings

The [reference settings](../iterm2/reference/) are two files that show the settings every theme shares on the owner's Mac:

- [`parent-profile.json`](../iterm2/reference/parent-profile.json): the owner's parent profile, "Default", every key of it except what belongs to one Mac (its GUID and the keys that hold a path).
- [`app-settings.json`](../iterm2/reference/app-settings.json): a chosen set of iTerm2 app settings, as preference keys with values: the window theme, the margins, the pane titles, a status bar for each pane, the proxy icon, dimming and the toolbelt.

[The list of changed settings](changed-settings.md) says which of them differ from iTerm2's defaults, where each one is in the Settings window, and why. Apply the ones you want there, by hand:

- A parent profile setting: Settings › Profiles, select "Default", then the tab the list names.
- An app setting: Settings › Appearance (the window theme, the margins, pane titles, status bars, proxy icon and dimming), or View › Show Toolbelt for the toolbelt.

No command applies the reference settings: `./sync.sh reference` only copies them from the owner's Mac into the repo.

### A prompt

Each theme has a Starship prompt, [`themes/<theme>/starship.toml`](../themes/). It needs Starship (`brew install starship`), the fonts, and `eval "$(starship init bash)"` in your shell's startup file.

- **One prompt everywhere:** copy the theme's file to `~/.config/starship.toml`.
- **The prompt that matches each window**, as the owner has it: [`bash/bashrc`](../bash/bashrc) reads iTerm2's profile name from `ITERM_PROFILE` once per shell and points `STARSHIP_CONFIG` at that theme's file (`SPRITE`, `NODE`, `PHOSPHOR`, `SURAMAR` or `SAKURA`); any other window uses `~/.config/starship.toml`, which the owner links to NODE's. To do this without the rest of `bashrc`, copy its "Prompt per theme" block into your own startup file and set `_terminal_root` to the folder that holds `themes/`.

### The Bash startup files

[`bash/bash_profile`](../bash/bash_profile) runs for login shells (PATH, Homebrew) and sources `~/.bashrc`; [`bash/bashrc`](../bash/bashrc) sets up interactive shells: bash-completion, the prompt per theme, iTerm2 shell integration and `hexswatch`. They need Bash 5, Starship and bash-completion:

```sh
brew install bash starship bash-completion@2
```

Then choose:

- **Link** them (the owner's way): the files follow every change to the repo, and `bashrc` finds the themes' prompts through its own link. Move your own `~/.bash_profile` and `~/.bashrc` aside first, then link as in [Symlinks](#symlinks).
- **Copy** them: they stay as they are when you copy them. `bashrc` looks for the prompts in `themes/` next to its own folder, so in a copy set `_terminal_root` to the repo's folder, or the theme windows get no prompt file.

Bash 5 as your login shell is a separate step: [Login shell](#login-shell).

### The Claude Code theme

1. Copy [`claude-code/terminal.json`](../claude-code/terminal.json) to `~/.claude/themes/terminal.json`.
2. In Claude Code, run `/theme` and pick it.

It takes its colors from the ANSI colors, so each iTerm2 window shows it in its own theme's palette.

### Auto-swatches

Auto-swatches are the eight triggers `Auto-swatches 1` to `Auto-swatches 8` in every theme's profile: iTerm2 gives up to eight hex codes per line a swatch. They need two things:

1. iTerm2's Python runtime: Scripts › Manage › Install Python Runtime, then restart iTerm2.
2. The script they call, [`auto-swatches/hex_sgr.py`](../auto-swatches/hex_sgr.py), in `~/Library/Application Support/iTerm2/Scripts/AutoLaunch/` (copy or link it there).

Without both, the triggers point to a script that is missing. To turn them off, set `"disabled": true` on all eight triggers in the profile file you copied, or switch them off in Settings › Profiles › Advanced › Triggers.

### Daily tooling

The owner keeps the repo and the live profiles in step with `./sync.sh` (`status`, `pull`, `push`, `reference`), checks contrast with `python3 tools/contrast.py <theme>` and builds profiles with `iterm2/build.py`. You need none of it to copy a part. It runs through `uv` (`brew install uv`), which these commands name when it is missing.

## Set up a Mac as the owner does

What you need first: macOS, iTerm2 and [Homebrew](https://brew.sh). Then clone or copy the repo to `~/.terminal` and work from it:

```sh
cd ~/.terminal
```

Do the steps in order. Each starts with its check; skip a step whose check already passes. Two steps need `sudo` or change your login shell; they say so first.

### Homebrew packages

Check: `brew list --formula bash starship bash-completion@2 uv` and `brew list --cask font-share-tech-mono font-jetbrains-mono-nerd-font` list every package.

```sh
brew install bash starship bash-completion@2 uv
brew install --cask font-share-tech-mono font-jetbrains-mono-nerd-font
```

### Symlinks

Check: `./sync.sh status` prints `ok` for each line under `symlinks:`.

Five files in your home folder are links into the repo:

| Link | Points to |
|---|---|
| `~/.bash_profile` | `~/.terminal/bash/bash_profile` |
| `~/.bashrc` | `~/.terminal/bash/bashrc` |
| `~/.config/starship.toml` | `~/.terminal/themes/node/starship.toml` (the prompt outside a theme window) |
| `~/.claude/themes/terminal.json` | `~/.terminal/claude-code/terminal.json` |
| `~/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py` | `~/.terminal/auto-swatches/hex_sgr.py` |

For each line that is not `ok`: if a real file is there, move it aside under a name you choose (for example `mv ~/.bashrc ~/.bashrc.before-terminal`), then make the link:

```sh
mkdir -p ~/.config ~/.claude/themes ~/Library/Application\ Support/iTerm2/Scripts/AutoLaunch
ln -sfn ~/.terminal/bash/bash_profile ~/.bash_profile
ln -sfn ~/.terminal/bash/bashrc ~/.bashrc
ln -sfn ~/.terminal/themes/node/starship.toml ~/.config/starship.toml
ln -sfn ~/.terminal/claude-code/terminal.json ~/.claude/themes/terminal.json
ln -sfn ~/.terminal/auto-swatches/hex_sgr.py ~/Library/Application\ Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py
```

`ln -sfn` replaces whatever is at the link's place, so move a real file aside first.

On a Mac linked while PHOSPHOR was the default profile, status prints `BROKEN` for `~/.config/starship.toml`: run the `starship.toml` line above to link it to NODE's prompt.

### Git hooks

Check: `./sync.sh status` prints `ok` under `git hooks:`.

```sh
git -C ~/.terminal config core.hooksPath githooks
```

The hooks check commit messages and script shebangs.

### iTerm2 shell integration

Check: `test -f ~/.iterm2_shell_integration.bash && echo ok`.

```sh
curl -fsSL https://iterm2.com/shell_integration/bash -o ~/.iterm2_shell_integration.bash
```

`bash/bashrc` loads it after the prompt.

### Login shell

This step needs `sudo` and changes your login shell: both commands ask for your password.

1. Check: `grep -x /opt/homebrew/bin/bash /etc/shells` prints the path. If not, add Bash 5 to the list of allowed shells (**sudo**):

   ```sh
   echo /opt/homebrew/bin/bash | sudo tee -a /etc/shells
   ```

2. Check: `dscl . -read "/Users/$USER" UserShell` prints `UserShell: /opt/homebrew/bin/bash`. If not, make it your login shell (**changes your login shell**; asks for your password):

   ```sh
   chsh -s /opt/homebrew/bin/bash
   ```

New windows start Bash 5. Undo with `chsh -s /bin/zsh`.

### launchd PATH

This step needs `sudo`. It gives apps started from the Dock or Finder the Homebrew PATH, and takes effect after a reboot.

Check: `launchctl getenv PATH` prints `/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin`.

```sh
sudo launchctl config user path "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
```

### The themes

Check: `./sync.sh status` prints `ok       live <theme>.json matches` for every theme.

```sh
./sync.sh push sprite
./sync.sh push node
./sync.sh push phosphor
./sync.sh push suramar
./sync.sh push sakura
```

The first push of a theme makes iTerm2's Dynamic Profiles folder and the theme's live profile; iTerm2 loads it at once. A later Settings edit to a theme comes back into the repo with `./sync.sh pull <theme>`.

### The default profile

The default profile is your own choice, made in iTerm2's Settings window; the owner's is NODE. In iTerm2: Settings › Profiles, select NODE (or the theme you choose), then Other Actions… › Set as Default. New windows then open with it.

Check: in a new window (Cmd+N), `echo $ITERM_PROFILE` prints `NODE` (or the name you chose).

### The app settings

In iTerm2's Settings window:

1. Settings › Appearance › General › Theme (the window theme): **Minimal**, so the title bar, tab bar and toolbelt take the terminal background of the active tab's theme, and the whole window changes with the tab.
2. The other app settings in [`iterm2/reference/app-settings.json`](../iterm2/reference/app-settings.json): the margins, pane titles, a status bar for each pane, the proxy icon and dimming under Settings › Appearance, and Session Status in the toolbelt (View › Show Toolbelt, then pick its tools). [The list of changed settings](changed-settings.md) gives each value and where it is.
3. If you want the owner's parent profile too, apply the settings the list names for "Default" (Settings › Profiles › Default).

Quit and reopen iTerm2 to see the margins.

Check: `./sync.sh status` prints `ok` for both lines under `reference settings:`. On another person's Mac it prints `DIFFERS` wherever their settings differ from the owner's; that is no fault.

### Python runtime

Auto-swatches need it ([Auto-swatches](#auto-swatches)).

Check: `test -d ~/Library/Application\ Support/iTerm2/uv && echo ok`.

In iTerm2: Scripts › Manage › Install Python Runtime, then restart iTerm2.

### Reboot

Reboot once, so the launchd PATH and the login shell apply everywhere.

## Check a finished setup

- `./sync.sh status` prints only `ok` lines.
- `python3 tools/contrast.py <theme>` prints only `ok` grades, for `sprite`, `node`, `phosphor`, `suramar` and `sakura`.
- `printf '#A33A2E and #2E6BA3 and #C9CFC2\n'` shows three swatches in every theme's window (auto-swatches).
