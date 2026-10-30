# SPRITE terminal environment

A personal terminal setup (Bash 5, Starship, iTerm2) themed after Otacon's "SPRITE Ver.2.21" photo viewer in *Metal Gear Solid 2*.

## Language

### Palettes

**Light palette**:
The master set of terminal colors, shown when macOS is in Light mode. Every other palette is derived from it.
_Avoid_: light theme, default colors

**Dimmed palette**:
The Light palette at reduced brightness, shown when macOS is in Dark mode. Still a light-background palette.
_Avoid_: dark theme, dark palette, night mode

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
Swatches iTerm2 adds to normal shell output and Claude Code without piping, limited to the first hex code on each line. Off by default.
_Avoid_: hex trigger, SGR trigger, auto-tint
