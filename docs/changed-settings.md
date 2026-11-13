# Changed settings

The iTerm2 settings the owner changed from iTerm2's defaults, with each value and a one-line reason, so you can choose which to copy. Written by hand. Where to apply them: [the manual setup guide](manual-setup.md#the-shared-settings). The exact values are in the [reference settings](../iterm2/reference/) and the [theme profiles](../iterm2/).

"Where" says which file holds the setting:

- **Parent profile**: iTerm2's profile named "Default" ([`parent-profile.json`](../iterm2/reference/parent-profile.json)). A theme takes from it every setting it leaves out; a setting a theme sets itself wins.
- **App setting**: one of iTerm2's app settings, for every profile ([`app-settings.json`](../iterm2/reference/app-settings.json)).
- **Theme profile**: the same in all four themes unless the row says otherwise, set in each theme's `iterm2/<theme>/profile.json` or, where it equals the parent profile's value, left out there and taken from the parent profile.

A reason marked **open** is one the repo's documents do not give; the owner adds it.

The Settings window labels follow iTerm2 3.7 and may differ in another version; a key in backticks is the exact preference or profile key.

## Parent profile

These show only in a window that uses "Default" itself: every theme sets its own colors, font and triggers.

| Setting | Where | Value | Reason |
|---|---|---|---|
| Colors (all 54 color keys, both modes) | Parent profile | the Catppuccin Mocha palette, the Mac's one custom color preset | **Open.** |
| Profiles › Text › Font | Parent profile | JetBrains Mono Nerd Font Mono, Regular, 14 (`JetBrainsMonoNFM-Regular 14`) | **Open.** |
| Profiles › Advanced › Triggers | Parent profile | two triggers: Enter Workgroup "Claude Code" when a job named `claude` starts, Exit Workgroup when it ends | Added by iTerm2 › Install Claude Code Integration (its Auto-Enter Workgroup step). They do nothing on a Mac without that integration's "Claude Code" workgroup, and they reach no theme window, since each theme's own triggers replace them. |

## App settings

| Setting | Where | Value | Reason |
|---|---|---|---|
| Appearance › Panes: side margins (`TerminalMargin`) | App setting | 30 (default 5) | **Open.** |
| Appearance › Panes: top and bottom margins (`TerminalVMargin`) | App setting | 10 (default 2) | **Open.** |
| Appearance › Panes: show the pane title even with one pane (`ShowPaneTitlesEvenIfOnlyOnePane`) | App setting | on (default off) | **Open.** |
| Appearance › Panes: a separate status bar for each pane (`SeparateStatusBarsPerPane`) | App setting | on (default off) | **Open.** |
| Appearance › Windows: the proxy icon in the title bar (`EnableProxyIcon`) | App setting | on (default off) | **Open.** |
| Appearance › Dimming: dim inactive split panes (`DimInactiveSplitPanes`) | App setting | off (default on) | **Open.** |
| Appearance › Dimming: dimming amount (`SplitPaneDimmingAmount`) | App setting | 0.14 (default 0.4) | Has no effect while dimming is off. **Open** why it was lowered. |
| Toolbelt tools (`ToolbeltTools`) | App setting | Session Status only | Added by iTerm2 › Install Claude Code Integration (its Show Toolbelt step); Session Status shows the state of Claude Code sessions. |
| Profiles › Other Actions › Set as Default | App setting (not in the reference settings: the value is a GUID) | NODE | New windows open with NODE, the Default profile. |

One app setting equals iTerm2's default on purpose: Appearance › General › Theme is **Automatic** (`TabStyleWithAutomaticOption` 4), so the title bar, tab bar and toolbelt follow the macOS appearance; the Minimal theme copied the terminal background into them instead ([SPRITE's design doc](../themes/sprite/design.md#chrome)).

## Theme profiles

| Setting | Where | Value | Reason |
|---|---|---|---|
| Profiles › Text › Font | Theme profile | Share Tech Mono, Regular, 14 | The themes' text font, closest to the screens' squared capitals; 14 is the size the owner reached with four presses of Cmd+- from 18. |
| Profiles › Text › Use a different font for non-ASCII text, and its font | Theme profile | on; JetBrains Mono Nerd Font Mono, Regular, 10 | Share Tech Mono has no Nerd Font icons; 10 keeps the earlier 4 pt gap below the text. |
| Profiles › Text › Use bold font | Theme profile | off | Share Tech Mono has one weight; bold text uses the brighter bold color. |
| Profiles › Text › Use ligatures | Theme profile | on | **Open.** |
| Profiles › Text › Blinking cursor | Theme profile | on | A blinking block, like the input fields on the source screens (NODE's CODENAME field). |
| Profiles › Text › Blinking text allowed (`Blink Allowed`) | Theme profile | on | **Open.** |
| `Animate Movement` | Theme profile | on | **Open.** |
| Profiles › Window › Transparency | Theme profile | 0 | The background is the palette's color exactly. |
| Profiles › Window › Blur | Theme profile | off (radius 4, which has no effect while blur is off) | The background is the palette's color exactly. |
| Profiles › Session › Status bar enabled, and its layout | Theme profile | on; a git component and a fixed spacer, auto-rainbow Automatic | The same bar in every theme; auto-rainbow colors its text, so no status bar color enters a palette. |
| Profiles › Keys › Left Option key | Theme profile | Esc+ | Option with a letter reaches Bash as Meta, so Option+B and Option+F move by word in every window. |
| Profiles › Keys › Key Mappings | Theme profile | Option+←/→ move by word, Cmd+←/→ to the start or end of the line, Option+Delete deletes a word, Cmd+Delete deletes to the line start, Forward Delete deletes a character, Option+Forward Delete deletes the next word | macOS text-editing keys in the shell. **Open** whether that is the whole reason. |
| Profiles › Colors › Tab color | Theme profile | on, from the palette | The tab color is the one chrome color a profile controls. |
| Profiles › Colors › Use different colors for light and dark mode | Theme profile | on | SPRITE shows its Light palette or its Dimmed palette by the macOS appearance; the other themes carry their single palette in both. |
| Profiles › Advanced › Triggers | Theme profile | the eight Auto-swatches triggers, also in interactive apps, with interpolated strings | Auto-swatches: a swatch for up to eight hex codes per line, in shell output and in Claude Code. |
| `Rewritable` | Theme profile | on | A Settings edit to a theme is written back to its live profile, so `./sync.sh pull` can bring it into the repo. |
