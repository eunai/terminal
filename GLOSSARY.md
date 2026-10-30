# SPRITE terminal

The words this repo uses for the terminal experience it shapes in iTerm2.

## Hex colors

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
Swatches iTerm2 adds to all terminal output without piping, limited to the first hex code on each line. Off by default.
_Avoid_: hex trigger, SGR trigger, auto-tint
