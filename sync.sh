#!/usr/bin/env bash
# Keep ~/.terminal and the live iTerm2 Dynamic Profile in step.
#   ./sync.sh status   show what differs (symlinks, live profile, palette)
#   ./sync.sh pull     live sprite.json -> iterm2/sprite.json -> palette.json + presets
#   ./sync.sh push     palette.json -> iterm2/sprite.json + presets -> live sprite.json
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIVE="$HOME/Library/Application Support/iTerm2/DynamicProfiles/sprite.json"
REPO="$ROOT/iterm2/sprite.json"
TOOL="$ROOT/tools/build-iterm.py"

same_json() { python3 -I "$TOOL" same "$1" "$2"; }

# True when palette.json holds no edits beyond what iterm2/sprite.json already has.
palette_clean() {
  local tmp rc=0; tmp="$(mktemp)"
  python3 -I "$TOOL" extract "$tmp" >/dev/null
  same_json "$tmp" "$ROOT/iterm2/palette.json" || rc=1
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

status() {
  echo "symlinks:"
  check_link "$HOME/.bash_profile" "$ROOT/bash/bash_profile"
  check_link "$HOME/.bashrc" "$ROOT/bash/bashrc"
  check_link "$HOME/.config/starship.toml" "$ROOT/starship/starship.toml"

  echo "iTerm2 profile:"
  if [[ ! -f "$LIVE" ]]; then
    echo "  MISSING  live profile (run ./sync.sh push)"
  elif same_json "$LIVE" "$REPO"; then
    echo "  ok       live sprite.json matches iterm2/sprite.json"
  else
    echo "  DIFFERS  live sprite.json changed (edited in iTerm2 Settings?) -> ./sync.sh pull"
  fi

  echo "palette:"
  if palette_clean; then
    echo "  ok       palette.json matches iterm2/sprite.json"
  else
    echo "  DIFFERS  palette.json has unpushed edits -> ./sync.sh push"
  fi
}

pull() {
  if ! palette_clean; then
    echo "palette.json has unpushed edits and pull would replace them." >&2
    echo "Save them elsewhere, run git checkout iterm2/palette.json, pull, re-apply them, push." >&2
    exit 1
  fi
  cp "$LIVE" "$REPO"
  python3 -I "$TOOL" extract
  python3 -I "$TOOL" build   # refresh presets and normalise formatting
  cp "$REPO" "$LIVE"
  echo "pulled live profile into $ROOT"
}

push() {
  if [[ -f "$LIVE" ]] && ! same_json "$LIVE" "$REPO"; then
    echo "live sprite.json has changes that are not in iterm2/sprite.json." >&2
    echo "Save your palette.json edits elsewhere, run git checkout iterm2/palette.json, pull, re-apply them, push." >&2
    exit 1
  fi
  python3 -I "$TOOL" build
  mkdir -p "$(dirname "$LIVE")"
  cp "$REPO" "$LIVE"
  echo "pushed to $LIVE (iTerm2 reloads it automatically)"
}

case "${1:-status}" in
  status) status ;;
  pull) pull ;;
  push) push ;;
  *) echo "usage: $0 {status|pull|push}" >&2; exit 2 ;;
esac
