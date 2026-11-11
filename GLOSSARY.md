# Screen terminal themes

A personal terminal setup (Bash 5, Starship, iTerm2 on macOS, Windows Terminal on Windows) with themes taken from screens (game screens and real-world displays) and from game scenes.

## Language

### Platforms

**Platform**:
An operating system the themes run on: macOS or native Windows. Each platform has its own terminal app and shell (Windows: Windows Terminal and Bash in Git Bash); a theme's palette is shared by all platforms.
_Avoid_: OS target, environment

**Terminal app**:
The program that draws the window and holds the profiles and colors. iTerm2 on macOS, Windows Terminal on Windows.
_Avoid_: shell, terminal (alone), emulator

**Shell**:
The program that runs commands and draws the prompt inside a terminal app. Bash 5 on both platforms (Git Bash on Windows).
_Avoid_: terminal, console

### Themes

**Theme**:
A named look (terminal app profile, palette, prompt) taken from a game screen, a real-world display, or a game scene (a place in a game world). SPRITE and NODE come from *Metal Gear Solid 2* screens; SURAMAR comes from a scene. Each theme is its own profile; the person picks one per window.
_Avoid_: skin, color scheme, preset

**SPRITE**:
The theme taken from Otacon's photo viewer ("SPRITE Ver.2.21").

**SURAMAR**:
The theme taken from the city of Suramar at dusk in *World of Warcraft: Legion*: a lifted violet night sky, lavender stone and the fel-green beam. A dark theme with a mid-dark background rather than a near-black one.

**NODE**:
The theme taken from the Name Entry screen Raiden fills in at a Node ("Not 'Nerd' — Node").
_Avoid_: Nerd, login theme

**PHOSPHOR**:
The theme taken from amber phosphor screens: 1980s amber monochrome CRTs (the early Bloomberg Terminal) and the amber Pip-Boy in *Fallout: New Vegas*.
_Avoid_: Pip-Boy theme, amber theme, CRT theme

**Default profile**:
The theme new windows open with, in the terminal app on each platform. PHOSPHOR is the default profile on macOS and Windows.
_Avoid_: main theme, "Default" (the parent profile's name)

**Live profile**:
The copy of a theme's profile that the terminal app loads: `DynamicProfiles/<theme>.json` for iTerm2, the theme's profile and color schemes inside `settings.json` for Windows Terminal.
_Avoid_: dynamic profile (when meaning this copy), installed profile

**Parent profile**:
The iTerm2 profile named "Default" that every theme's profile inherits from. A setting a theme's profile leaves out takes the parent profile's value.
_Avoid_: Default profile, base profile

**Baseline**:
The approved settings the repo owns and all themes share: the parent profile's settings and a chosen set of iTerm2 app settings. A theme owns only its identity and its colors (the status bar text color included); every other setting comes from the baseline. iTerm2 only, for now.
_Avoid_: shared profile, defaults

**Settings edit**:
A change the person makes to a live profile in the terminal app's Settings window (iTerm2 or Windows Terminal). A pull brings it into the repo.
_Avoid_: manual edit, iTerm2 change

**Capture**:
To read the parent profile and the chosen iTerm2 app settings into the repo as a pending capture. Not a pull: a pull brings a Settings edit of one theme's live profile into the repo.
_Avoid_: pull (for this), export, snapshot

**Pending capture**:
Captured settings that wait for the person's approval; once approved, they become the baseline.
_Avoid_: staged settings, draft baseline

**Claude Code theme**:
The one color theme Claude Code uses in every window, on every platform. It takes its colors from the ANSI colors, so each window shows them in its own theme's palette.
_Avoid_: Claude theme (alone), /theme setting

**Preset**:
A `.itermcolors` file that a build writes from a palette, for import into other iTerm2 profiles.
_Avoid_: color scheme, theme

**Color scheme**:
A Windows Terminal color set in `settings.json` that a build writes from a palette, with Windows Terminal's 20 keys. Each theme's Windows Terminal profile names a light and a dark one: `SPRITE Light` and `SPRITE Dimmed` for SPRITE's palette pair, and one scheme (`NODE`, `PHOSPHOR`) named for both modes for a single palette.
_Avoid_: preset, palette (for the Windows Terminal copy)

### Palettes

**Palette pair**:
A Light palette and the Dimmed palette derived from it; the platform's light or dark mode picks which one shows. SPRITE has a palette pair. In code, `paired`.
_Avoid_: two palettes, dual palette

**Single palette**:
One palette shown in both light and dark mode. NODE and PHOSPHOR each have a single palette.
_Avoid_: one-mode palette, unpaired palette

**Light palette**:
SPRITE's master set of terminal colors, shown when the platform is in light mode. SPRITE's Dimmed palette is derived from it.
_Avoid_: light theme, default colors

**Dimmed palette**:
SPRITE's Light palette at reduced brightness, shown when the platform is in dark mode. Still a light-background palette.
_Avoid_: dark theme, dark palette, night mode

**NODE palette**:
NODE's single dark-background palette, shown in both light and dark mode.
_Avoid_: dark palette, Dimmed palette

**PHOSPHOR palette**:
PHOSPHOR's single dark-background palette of amber on warm black, shown in both light and dark mode.
_Avoid_: amber palette, dark palette

**SURAMAR palette**:
SURAMAR's single dark-background palette on a mid-dark violet-slate, shown in both light and dark mode.
_Avoid_: dusk palette, dark palette

**Surface color**:
A palette color that fills an area rather than drawing text: background, selection, tab color, cursor guide, ANSI 7 and 15.
_Avoid_: background colors (when meaning more than the terminal background)

**Dim text**:
Intentionally secondary text such as comments, suggestions, and agent hints, drawn in ANSI bright black.
_Avoid_: gray text, muted text

**Contrast target**:
The minimum WCAG ratio a palette color must keep against what it is drawn on.

### Window

**Chrome**:
The parts of an iTerm2 window outside the terminal text area: title bar, tab bar, and toolbelt.
_Avoid_: UI, frame, window colors

**Toolbelt**:
iTerm2's right-hand side panel holding tools such as Profiles and Session Status.
_Avoid_: sidebar, Profiles tab, session panel

**Tab color**:
The per-profile color iTerm2 paints on a session's tab in the tab bar.

### Prompt

**Panel**:
A block of the Starship prompt with its own fixed background color, such as the SPRITE tag, the directory, or git status.
_Avoid_: segment, pill, powerline

**Label**:
A prompt element drawn on the terminal background: a name in ANSI white and a value in ANSI bright white. NODE and PHOSPHOR write the name in spaced capitals with a colon (`DIR : …/lockpaw`); SURAMAR writes it as a lowercase word and separates labels with `·` (`dir …/lockpaw · branch main`). NODE, PHOSPHOR and SURAMAR use labels where SPRITE uses panels.
_Avoid_: field, tag

**Failure line**:
The prompt line shown only after a failed command: a quote from the theme's source and the exit code. Otacon in SPRITE, the Colonel in NODE, a RobCo terminal lockout warning in PHOSPHOR, "The Nightwell falters" in SURAMAR.
_Avoid_: error line, Otacon line

### Hex colors

**Hex code**:
A color written in terminal text as `#` plus exactly six hex digits (`#RRGGBB`). Short `#RGB` and 8-digit forms are not hex codes.
_Avoid_: hex color, color code

**Swatch**:
A hex code shown with its own color as the background and black or white text, whichever reads better.
_Avoid_: tint, highlight, preview

**On-demand swatches**:
Swatches you get by piping output through `hexswatch`; every hex code on every line gets one.
_Avoid_: hexswatch filter

**Auto-swatches**:
Swatches iTerm2 (only) adds to normal shell output and Claude Code without piping, covering up to the last eight hex codes on each line.
_Avoid_: hex trigger, SGR trigger, auto-tint

### Installation

**Component**:
A thing the installer can install on a Mac. A default component (the baseline and the themes; the fonts) is installed unless the person leaves it out; an optional component (the app settings, the Bash startup files, the Starship prompts, the Claude Code theme, auto-swatches) is installed only when the person or an agent selects it.
_Avoid_: part, module, feature

### Agents

**Coordinator**:
The main agent that owns the session, delegates the work to sub-agents, and edits no repository files beyond a trivial fix.
_Avoid_: orchestrator, manager, lead

**Verdict**:
Codex's final message in a review, ending in `VERDICT: APPROVED` or `VERDICT: CHANGES REQUESTED`. See [Agent workflow](docs/agents/agent-workflow.md).
_Avoid_: result, output, review log

**Work size**:
How much process a change needs, fixed at the end of a grill: small, specced, or ticketed. See [Agent workflow](docs/agents/agent-workflow.md).
_Avoid_: tier, scope, level

**Implementer pane**:
The iTerm2 pane in its own column to the right of the main pane, where an Opus implementer runs as a Claude session and runs its own Codex review loop. See [iTerm2 panes](docs/agents/iterm2.md).
_Avoid_: panel, tab, window

**Review pane**:
The iTerm2 pane directly below its **Implementer pane**, in which one Codex review runs as the interactive CLI, so the user watches it live. See [iTerm2 panes](docs/agents/iterm2.md).
_Avoid_: panel, tab, window

**Research pane**:
The iTerm2 pane in the row below the main pane, where a Claude session researches primary sources and writes its report to `docs/research/`. See [iTerm2 panes](docs/agents/iterm2.md).
_Avoid_: panel, tab, window
