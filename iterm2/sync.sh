# iTerm2's part of ./sync.sh: keeps the live iTerm2 Dynamic Profiles in step with iterm2/<theme>/profile.json.
# Sourced by ./sync.sh, which sets ROOT, and THEME and PALETTE before each call; not run on its own.
#   app_links    status lines for iTerm2's own symlinks
#   app_status   status lines for THEME: live profile, palette, triggers
#   app_pull     live <theme>.json -> iterm2/<theme>/profile.json -> palette.json,
#                auto-swatches/triggers.json and presets
#   app_push     palette.json + triggers.json -> profile.json + presets -> live <theme>.json

TOOL="$ROOT/iterm2/build.py"
TRIGGERS="$ROOT/auto-swatches/triggers.json"

# iterm2_theme: point LIVE, REPO_REL, REPO and SYNCED at THEME. The Theme module names the live file.
iterm2_theme() {
  LIVE="$(python3 -I "$TOOL" live "$THEME")"
  REPO_REL="iterm2/$THEME/profile.json"
  REPO="$ROOT/$REPO_REL"
  SYNCED="$ROOT/.git/$THEME-last-sync.json"   # live profile as of the last push or pull
}

same_json() { python3 -I "$TOOL" same "$1" "$2"; }

# True when a source file holds no edits beyond what the theme's profile.json already has.
#   source_clean <build.py extract command> <source file>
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
  git -C "$ROOT" show "HEAD:$REPO_REL" >"$tmp" 2>/dev/null && same_json "$LIVE" "$tmp" || rc=1
  rm "$tmp"
  return $rc
}

app_links() {
  check_link "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py" "$ROOT/auto-swatches/hex_sgr.py"
}

app_status() {
  iterm2_theme
  if [[ ! -f "$LIVE" ]]; then
    echo "  MISSING  live $THEME.json (run ./sync.sh push $THEME)"
  elif same_json "$LIVE" "$REPO"; then
    echo "  ok       live $THEME.json matches $REPO_REL"
  elif live_unchanged; then
    echo "  DIFFERS  $REPO_REL has unpushed edits -> ./sync.sh push $THEME"
  else
    echo "  DIFFERS  live $THEME.json changed (edited in iTerm2 Settings?) -> ./sync.sh pull $THEME"
  fi
  if palette_clean; then
    echo "  ok       palette.json matches $REPO_REL"
  else
    echo "  DIFFERS  palette.json has unpushed edits -> ./sync.sh push $THEME"
  fi
  if triggers_clean; then
    echo "  ok       auto-swatches/triggers.json matches $REPO_REL"
  else
    echo "  DIFFERS  auto-swatches/triggers.json has unpushed edits -> ./sync.sh push $THEME"
  fi
}

app_pull() {
  iterm2_theme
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

app_push() {
  iterm2_theme
  if [[ -f "$LIVE" ]] && ! same_json "$LIVE" "$REPO" && ! live_unchanged; then
    echo "live $THEME.json has changes that are not in $REPO_REL." >&2
    echo "Save your palette.json edits elsewhere, run git checkout themes/$THEME/palette.json, pull $THEME, re-apply them, push $THEME." >&2
    exit 1
  fi
  python3 -I "$TOOL" build "$THEME"
  mkdir -p "$(dirname "$LIVE")"
  cp "$REPO" "$LIVE"
  cp "$REPO" "$SYNCED"
  echo "pushed to $LIVE (iTerm2 reloads it automatically)"
}
