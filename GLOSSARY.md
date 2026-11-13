# Screen terminal themes

A personal terminal setup (Bash 5, Starship, iTerm2 on macOS) with themes taken from screens (game screens and real-world displays), from game scenes, and from a subject.

## Language

### Platforms

**Platform**:
The operating system the themes run on: macOS, the one platform.
_Avoid_: OS target, environment

**Terminal app**:
The program that draws the window and holds the profiles and colors: iTerm2, the one terminal app.
_Avoid_: shell, terminal (alone), emulator

**Shell**:
The program that runs commands and draws the prompt inside a terminal app: Bash 5.
_Avoid_: terminal, console

### Themes

**Theme**:
A named look (terminal app profile, palette, prompt) taken from a game screen, a real-world display, a game scene (a place in a game world), or a subject (a thing from nature, with no screen or scene behind it). SPRITE and NODE come from *Metal Gear Solid 2* screens; SURAMAR comes from a scene; SAKURA comes from a subject. Each theme is its own profile; the person picks one per window.
_Avoid_: skin, color scheme, preset

**SPRITE**:
The theme taken from Otacon's photo viewer ("SPRITE Ver.2.21").

**SURAMAR**:
The theme taken from the city of Suramar at dusk in *World of Warcraft: Legion*: a lifted violet night sky, lavender stone and the fel-green beam. A dark theme with a mid-dark background rather than a near-black one.

**SAKURA**:
The theme taken from a subject, cherry blossom at night: blossom pink text on a plum near-black, with a deep blossom pink cursor and tag.
_Avoid_: pink theme, cherry theme

**NODE**:
The theme taken from the Name Entry screen Raiden fills in at a Node ("Not 'Nerd' — Node").
_Avoid_: Nerd, login theme

**PHOSPHOR**:
The theme taken from amber phosphor screens: 1980s amber monochrome CRTs (the early Bloomberg Terminal) and the amber Pip-Boy in *Fallout: New Vegas*.
_Avoid_: Pip-Boy theme, amber theme, CRT theme

**Default profile**:
The theme new windows open with in iTerm2: NODE.
_Avoid_: main theme, "Default" (the parent profile's name)

**Live profile**:
The copy of a theme's profile that iTerm2 loads, its Dynamic Profile file for the theme.
_Avoid_: dynamic profile (when meaning this copy), installed profile

**Parent profile**:
The iTerm2 profile named "Default" that every theme's profile inherits from. A setting a theme's profile leaves out takes the parent profile's value.
_Avoid_: Default profile, base profile

**Reference settings**:
The copy in the repo of the parent profile and of the chosen iTerm2 app settings (`iterm2/reference/`), which a person reads and applies by hand in iTerm2's Settings window. The tool reads them from the Mac (`./sync.sh reference`) and never writes them to one.
_Avoid_: baseline, shared profile, defaults

**Settings edit**:
A change the person makes to a live profile in iTerm2's Settings window. A pull brings it into the repo.
_Avoid_: manual edit, iTerm2 change

**Claude Code theme**:
The one color theme Claude Code uses in every window. It takes its colors from the ANSI colors, so each window shows them in its own theme's palette.
_Avoid_: Claude theme (alone), /theme setting

**Preset**:
A `.itermcolors` file that a build writes from a palette, for import into other iTerm2 profiles.
_Avoid_: color scheme, theme

### Palettes

**Palette pair**:
A Light palette and the Dimmed palette derived from it; macOS's light or dark mode picks which one shows. SPRITE has a palette pair. In code, `paired`.
_Avoid_: two palettes, dual palette

**Single palette**:
One palette shown in both light and dark mode. NODE, PHOSPHOR, SURAMAR and SAKURA each have a single palette.
_Avoid_: one-mode palette, unpaired palette

**Light palette**:
SPRITE's master set of terminal colors, shown when macOS is in light mode. SPRITE's Dimmed palette is derived from it.
_Avoid_: light theme, default colors

**Dimmed palette**:
SPRITE's Light palette at reduced brightness, shown when macOS is in dark mode. Still a light-background palette.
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

**SAKURA palette**:
SAKURA's single dark-background palette of blossom pink on plum near-black, shown in both light and dark mode.
_Avoid_: pink palette, dark palette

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

**Window theme**:
iTerm2's Appearance › General › Theme setting, which decides how the chrome is drawn; Minimal, under which the chrome takes the terminal background of the active tab's theme.
_Avoid_: theme (alone), tab style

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
A prompt element drawn on the terminal background: a name in ANSI white and a value in ANSI bright white. NODE, PHOSPHOR and SAKURA write the name in spaced capitals with a colon (`DIR : …/lockpaw`); SURAMAR writes it as a lowercase word and separates labels with `·` (`dir …/lockpaw · branch main`). NODE, PHOSPHOR, SURAMAR and SAKURA use labels where SPRITE uses panels.
_Avoid_: field, tag

**Failure line**:
The prompt line shown only after a failed command: a quote from the theme's source and the exit code. Otacon in SPRITE, the Colonel in NODE, a RobCo terminal lockout warning in PHOSPHOR, "The Nightwell falters" in SURAMAR. SAKURA's "The petals fall." is the repo's own words, not a quote: a subject has no source to quote.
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
Swatches iTerm2 adds to normal shell output and Claude Code without piping, covering up to the last eight hex codes on each line.
_Avoid_: hex trigger, SGR trigger, auto-tint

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
