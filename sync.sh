#!/usr/bin/env bash
# Keep ~/.terminal and the terminal app's live profiles in step. Themes are the folders in themes/.
#   ./sync.sh status [theme]   show what differs (symlinks; per theme: live profile, palette, triggers)
#                              no theme: every theme
#   ./sync.sh pull [theme]     live profile -> the terminal app's profile in the repo -> palette.json
#                              (iTerm2: also auto-swatches/triggers.json and presets)   (no theme: sprite)
#   ./sync.sh push [theme]     palette.json -> the terminal app's profile in the repo -> live profile
#                              (no theme: sprite)
# The terminal app follows the platform (macOS: iTerm2; Git Bash: Windows Terminal). TERMINAL_APP=<folder>
# chooses it instead, as tests do; that folder's sync.sh (iterm2/sync.sh, windows-terminal/sync.sh)
# does the per-theme work.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

themes() { local d; for d in "$ROOT"/themes/*/; do [[ -f "$d/palette.json" ]] && basename "$d"; done; }

usage() {
  echo "usage: [TERMINAL_APP=iterm2|windows-terminal] $0 {status|pull|push} [theme]" >&2
  echo "themes: $(themes | tr '\n' ' ' | sed 's/ $//')" >&2
  echo "TERMINAL_APP: the terminal app to sync; default from the platform (macOS: iterm2; Git Bash: windows-terminal)" >&2
  exit 2
}

# platform_app: the terminal app folder for this platform, or nothing.
platform_app() {
  case "$(uname -s)" in
    Darwin) echo iterm2 ;;
    MINGW* | MSYS* | CYGWIN*) echo windows-terminal ;;
  esac
}

APP="${TERMINAL_APP:-$(platform_app)}"
if [[ ! "$APP" =~ ^[a-z0-9-]+$ || ! -f "$ROOT/$APP/sync.sh" ]]; then
  echo "unknown terminal app: ${APP:-none for $(uname -s)}" >&2
  usage
fi

# use_theme NAME: set THEME and PALETTE; the terminal app's functions act on THEME.
use_theme() {
  THEME="$1"
  [[ " $(themes | tr '\n' ' ') " == *" $THEME "* ]] || { echo "unknown theme: $THEME" >&2; usage; }
  PALETTE="$ROOT/themes/$THEME/palette.json"
}

check_link() {
  local link="$1" target="$2"
  if [[ -L "$link" && "$(readlink "$link")" == "$target" ]]; then
    echo "  ok       $link -> $target"
  else
    echo "  BROKEN   $link (expected symlink to $target; run ./install.sh)"
  fi
}

# python3 for the terminal app's part, also in Git Bash where only python or py exists.
source "$ROOT/tools/python.sh"
source "$ROOT/tools/githooks.sh"   # hooks_path_set
# The terminal app's part: app_links, app_status, app_pull and app_push.
source "$ROOT/$APP/sync.sh"

status() {
  echo "symlinks:"
  check_link "$HOME/.bash_profile" "$ROOT/bash/bash_profile"
  check_link "$HOME/.bashrc" "$ROOT/bash/bashrc"
  check_link "$HOME/.config/starship.toml" "$ROOT/themes/phosphor/starship.toml"
  check_link "$HOME/.claude/themes/terminal.json" "$ROOT/claude-code/terminal.json"
  app_links

  echo "git hooks:"
  if hooks_path_set "$ROOT"; then
    echo "  ok       core.hooksPath -> $(git -C "$ROOT" config core.hooksPath)"
  else
    echo "  MISSING  core.hooksPath is not githooks (run ./install.sh)"
  fi
  local t
  for t in ${1:-$(themes)}; do
    use_theme "$t"
    echo "$(tr '[:lower:]' '[:upper:]' <<<"$THEME"):"
    app_status
  done
}

[[ $# -le 2 ]] || usage
case "${1:-status}" in
  status) if [[ $# -eq 2 ]]; then use_theme "$2"; fi; status "${@:2}" ;;
  pull) use_theme "${2:-sprite}"; app_pull ;;
  push) use_theme "${2:-sprite}"; app_push ;;
  *) usage ;;
esac
