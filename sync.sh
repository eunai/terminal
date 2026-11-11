#!/usr/bin/env bash
# Keep ~/.terminal and iTerm2's live profiles in step. Themes are the folders in themes/.
#   ./sync.sh status [theme]   show what differs (symlinks; per theme: live profile, palette, triggers)
#                              no theme: every theme
#   ./sync.sh pull [theme]     live profile -> iterm2/<theme>/profile.json -> palette.json,
#                              auto-swatches/triggers.json and presets   (no theme: sprite)
#   ./sync.sh push [theme]     palette.json -> iterm2/<theme>/profile.json -> live profile
#                              (no theme: sprite)
# macOS only: on another platform it stops before it changes anything. iterm2/sync.sh does the
# per-theme work.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/tools/platform.sh"   # require_macos
require_macos

themes() { local d; for d in "$ROOT"/themes/*/; do [[ -f "$d/palette.json" ]] && basename "$d"; done; }

usage() {
  echo "usage: $0 {status|pull|push} [theme]" >&2
  echo "themes: $(themes | tr '\n' ' ' | sed 's/ $//')" >&2
  exit 2
}

# use_theme NAME: set THEME and PALETTE; iTerm2's functions act on THEME.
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

source "$ROOT/tools/githooks.sh"   # hooks_path_set
# iTerm2's part: app_links, app_status, app_pull and app_push.
source "$ROOT/iterm2/sync.sh"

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
