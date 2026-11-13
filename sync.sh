#!/usr/bin/env bash
# Keep ~/.terminal and iTerm2's live profiles in step. Themes are the folders in themes/.
#   ./sync.sh status [theme]   show what differs (symlinks, git hooks, reference settings; per theme:
#                              live profile, palette, triggers)   no theme: every theme
#   ./sync.sh pull [theme]     live profile -> iterm2/<theme>/profile.json -> palette.json,
#                              auto-swatches/triggers.json and presets   (no theme: sprite)
#   ./sync.sh push [theme]     palette.json -> iterm2/<theme>/profile.json -> live profile
#                              (no theme: sprite)
#   ./sync.sh reference        iTerm2's preferences -> iterm2/reference/ (the parent profile and the
#                              chosen app settings); reads iTerm2's preferences, writes only the repo
# macOS only: on another platform it stops before it changes anything. Without uv it stops and
# names brew install uv and docs/manual-setup.md. The tool, terminal-themes
# (src/terminal_themes/sync.py), does the work.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/tools/platform.sh"   # require_macos, require_uv
require_macos
require_uv
export TERMINAL_THEMES_ROOT="$ROOT"   # the folder as this shell spells it, for the printed paths
exec uv run --quiet --frozen --project "$ROOT" terminal-themes --wrapper sync "$0" "$@"
