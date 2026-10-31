#!/usr/bin/env bash
# Keep ~/.terminal and the live iTerm2 Dynamic Profiles in step. Themes are the folders in themes/.
#   ./sync.sh status [theme]   show what differs (symlinks; per theme: live profile, palette, triggers)
#                              no theme: every theme
#   ./sync.sh pull [theme]     live <theme>.json -> themes/<theme>/profile.json -> palette.json,
#                              auto-swatches/triggers.json and presets      (no theme: sprite)
#   ./sync.sh push [theme]     palette.json + triggers.json -> profile.json + presets -> live <theme>.json
#                              (no theme: sprite)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIVE_DIR="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
TOOL="$ROOT/tools/build-iterm.py"
TRIGGERS="$ROOT/auto-swatches/triggers.json"

themes() { local d; for d in "$ROOT"/themes/*/; do [[ -f "$d/profile.json" ]] && basename "$d"; done; }

usage() {
  echo "usage: $0 {status|pull|push} [theme]" >&2
  echo "themes: $(themes | tr '\n' ' ' | sed 's/ $//')" >&2
  exit 2
}

# use_theme NAME: point LIVE, REPO, PALETTE and SYNCED at one theme.
use_theme() {
  THEME="$1"
  [[ " $(themes | tr '\n' ' ') " == *" $THEME "* ]] || { echo "unknown theme: $THEME" >&2; usage; }
  LIVE="$LIVE_DIR/$THEME.json"
  REPO="$ROOT/themes/$THEME/profile.json"
  PALETTE="$ROOT/themes/$THEME/palette.json"
  SYNCED="$ROOT/.git/$THEME-last-sync.json"   # live profile as of the last push or pull
}

same_json() { python3 -I "$TOOL" same "$1" "$2"; }

# True when a source file holds no edits beyond what the theme's profile.json already has.
#   source_clean <build-iterm.py extract command> <source file>
source_clean() {
  local tmp rc=0; tmp="$(mktemp)"
  python3 -I "$TOOL" "$1" "$THEME" "$tmp" >/dev/null
  same_json "$tmp" "$2" || rc=1
  rm "$tmp"
  return $rc
}
palette_clean() { source_clean extract "$PALETTE"; }
triggers_clean() { [[ ! -f "$TRIGGERS" ]] || source_clean extract-triggers "$TRIGGERS"; }

# True when iTerm2 has not touched the live profile since the last push or pull,
# so any difference from the repo file is an unpushed repo edit. Before the first
# sync, the last committed profile.json stands in for the last synced copy.
live_unchanged() {
  if [[ -f "$SYNCED" ]]; then
    same_json "$LIVE" "$SYNCED"; return
  fi
  local tmp rc=0; tmp="$(mktemp)"
  git -C "$ROOT" show "HEAD:themes/$THEME/profile.json" >"$tmp" 2>/dev/null && same_json "$LIVE" "$tmp" || rc=1
  rm "$tmp"
  return $rc
}

check_link() {
  local link="$1" target="$2"
  if [[ -L "$link" && "$(readlink "$link")" == "$target" ]]; then
    echo "  ok       $link -> $target"
  else
    echo "  BROKEN   $link (expected symlink to $target; run ./install.sh)"
  fi
}

status_theme() {
  use_theme "$1"
  local repo="themes/$THEME/profile.json"
  echo "$(tr '[:lower:]' '[:upper:]' <<<"$THEME"):"
  if [[ ! -f "$LIVE" ]]; then
    echo "  MISSING  live $THEME.json (run ./sync.sh push $THEME)"
  elif same_json "$LIVE" "$REPO"; then
    echo "  ok       live $THEME.json matches $repo"
  elif live_unchanged; then
    echo "  DIFFERS  $repo has unpushed edits -> ./sync.sh push $THEME"
  else
    echo "  DIFFERS  live $THEME.json changed (edited in iTerm2 Settings?) -> ./sync.sh pull $THEME"
  fi
  if palette_clean; then
    echo "  ok       palette.json matches $repo"
  else
    echo "  DIFFERS  palette.json has unpushed edits -> ./sync.sh push $THEME"
  fi
  if triggers_clean; then
    echo "  ok       auto-swatches/triggers.json matches $repo"
  else
    echo "  DIFFERS  auto-swatches/triggers.json has unpushed edits -> ./sync.sh push $THEME"
  fi
}

status() {
  echo "symlinks:"
  check_link "$HOME/.bash_profile" "$ROOT/bash/bash_profile"
  check_link "$HOME/.bashrc" "$ROOT/bash/bashrc"
  check_link "$HOME/.config/starship.toml" "$ROOT/themes/phosphor/starship.toml"
  check_link "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py" "$ROOT/auto-swatches/hex_sgr.py"

  echo "git hooks:"
  if [[ "$(git -C "$ROOT" config core.hooksPath 2>/dev/null)" == githooks ]]; then
    echo "  ok       core.hooksPath -> githooks"
  else
    echo "  MISSING  core.hooksPath is not githooks (run ./install.sh)"
  fi
  local t
  if [[ $# -gt 0 ]]; then
    status_theme "$1"
  else
    for t in $(themes); do status_theme "$t"; done
  fi
}

pull() {
  use_theme "$1"
  if ! palette_clean; then
    echo "themes/$THEME/palette.json has unpushed edits and pull would replace them." >&2
    echo "Save them elsewhere, run git checkout themes/$THEME/palette.json, pull, re-apply them, push." >&2
    exit 1
  fi
  if ! triggers_clean; then
    echo "auto-swatches/triggers.json has edits not pushed to $THEME and pull would replace them." >&2
    echo "Run ./sync.sh push $THEME first, or git checkout auto-swatches/triggers.json." >&2
    exit 1
  fi
  cp "$LIVE" "$REPO"
  python3 -I "$TOOL" extract "$THEME"
  python3 -I "$TOOL" extract-triggers "$THEME"
  python3 -I "$TOOL" build "$THEME"   # refresh presets and normalise formatting
  cp "$REPO" "$LIVE"
  cp "$REPO" "$SYNCED"
  echo "pulled live $THEME.json into $ROOT"
}

push() {
  use_theme "$1"
  if [[ -f "$LIVE" ]] && ! same_json "$LIVE" "$REPO" && ! live_unchanged; then
    echo "live $THEME.json has changes that are not in themes/$THEME/profile.json." >&2
    echo "Save your palette.json edits elsewhere, run git checkout themes/$THEME/palette.json, pull $THEME, re-apply them, push $THEME." >&2
    exit 1
  fi
  python3 -I "$TOOL" build "$THEME"
  mkdir -p "$LIVE_DIR"
  cp "$REPO" "$LIVE"
  cp "$REPO" "$SYNCED"
  echo "pushed to $LIVE (iTerm2 reloads it automatically)"
}

[[ $# -le 2 ]] || usage
case "${1:-status}" in
  status) if [[ $# -eq 2 ]]; then use_theme "$2"; fi; status "${@:2}" ;;
  pull) pull "${2:-sprite}" ;;
  push) push "${2:-sprite}" ;;
  *) usage ;;
esac
