# Windows Terminal's part of ./sync.sh: keeps each theme's profile and color schemes inside Windows
# Terminal's settings.json in step with windows-terminal/<theme>/profile.json. settings.json stays a
# real file (Windows Terminal does not reload Settings edits through a link) and holds the person's
# other profiles, schemes and global settings, which push and pull leave as they are.
# Sourced by ./sync.sh, which sets ROOT, and THEME and PALETTE before each call; not run on its own.
#   app_links    status lines for Windows Terminal's own symlinks (none)
#   app_status   status lines for THEME: live profile and schemes, palette
#   app_pull     settings.json -> windows-terminal/<theme>/profile.json -> palette.json (parts missing
#                from settings.json are restored from the repo)
#   app_push     palette.json -> windows-terminal/<theme>/profile.json -> settings.json

WT_TOOL="$ROOT/windows-terminal/build.py"

# wt_python: the first of python3, python, py that runs Python 3. Git Bash may lack python3, or find
# Windows' app-store stub under that name, which only fails.
wt_python() {
  local c
  for c in python3 python py; do
    if "$c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then echo "$c"; return; fi
  done
  echo "no Python 3 found as python3, python or py" >&2
  return 1
}
WT_PY="$(wt_python)" || exit 1

wt_tool() { "$WT_PY" -I "$WT_TOOL" "$@"; }

# wt_theme: point WT_LIVE, WT_REPO_REL, WT_REPO and WT_SYNCED at THEME. The Theme module names the
# live file. WT_SYNCED holds the theme's part of settings.json as of the last push or pull; it lives
# in the git folder (a file's path in a worktree, so ask git), apart from iTerm2's snapshot.
wt_theme() {
  WT_LIVE="$(wt_tool live "$THEME")"
  WT_REPO_REL="windows-terminal/$THEME/profile.json"
  WT_REPO="$ROOT/$WT_REPO_REL"
  WT_SYNCED="$(git -C "$ROOT" rev-parse --absolute-git-dir)/$THEME-windows-terminal-last-sync.json"
}

# wt_compare <build.py command> <file>: run a command that writes a temporary file, then compare it
# with <file>. Exit 0 same, 1 different, 3 when the command finds nothing to write, 4 when
# settings.json does not parse (build.py has said so).
wt_compare() {
  local tmp rc=0; tmp="$(mktemp)"
  wt_tool "$1" "$THEME" "$tmp" || rc=$?
  if [[ $rc -eq 0 ]]; then wt_tool same "$tmp" "$2" || rc=1; fi
  rm -f "$tmp"
  return $rc
}

wt_palette_clean() { wt_compare build "$WT_REPO"; }

# True when Windows Terminal has not touched the theme's part of settings.json since the last push or
# pull, so any difference from the repo file is an unpushed repo edit. Before the first sync, the
# last committed repo file stands in for the snapshot.
wt_live_unchanged() {
  if [[ -f "$WT_SYNCED" ]]; then
    wt_compare live-part "$WT_SYNCED"; return
  fi
  local tmp rc=0; tmp="$(mktemp)"
  git -C "$ROOT" show "HEAD:$WT_REPO_REL" >"$tmp" 2>/dev/null && wt_compare live-part "$tmp" || rc=1
  rm -f "$tmp"
  return $rc
}

# wt_write_live: merge the repo file into settings.json and record the snapshot.
wt_write_live() {
  wt_tool push "$THEME"
  wt_tool live-part "$THEME" "$WT_SYNCED"
}

app_links() { :; }

app_status() {
  wt_theme
  local rc=0
  wt_compare live-part "$WT_REPO" || rc=$?
  if [[ $rc -eq 0 ]]; then
    echo "  ok       live $THEME profile and schemes in settings.json match $WT_REPO_REL"
  elif [[ $rc -eq 3 ]]; then
    echo "  MISSING  live $THEME profile or schemes in settings.json (run ./sync.sh push $THEME)"
  elif [[ $rc -eq 4 ]]; then
    echo "  BROKEN   settings.json is not valid JSON; fix it in an editor"
  elif wt_live_unchanged; then
    echo "  DIFFERS  $WT_REPO_REL has unpushed edits -> ./sync.sh push $THEME"
  else
    echo "  DIFFERS  live $THEME profile or schemes in settings.json changed (edited in Windows Terminal Settings?) -> ./sync.sh pull $THEME"
  fi
  if wt_palette_clean; then
    echo "  ok       palette.json matches $WT_REPO_REL"
  else
    echo "  DIFFERS  palette.json has unpushed edits -> ./sync.sh push $THEME"
  fi
}

app_pull() {
  wt_theme
  if ! wt_palette_clean; then
    echo "themes/$THEME/palette.json has unpushed edits and pull would replace them." >&2
    echo "Save them elsewhere, run git checkout themes/$THEME/palette.json, pull, re-apply them, push." >&2
    exit 1
  fi
  local rc=0
  wt_tool pull "$THEME" >/dev/null || rc=$?
  if [[ $rc -eq 3 ]]; then
    echo "no live $THEME profile or schemes in $WT_LIVE to pull (run ./sync.sh push $THEME)." >&2
    exit 1
  fi
  [[ $rc -eq 0 ]] || exit 1
  wt_tool build "$THEME" >/dev/null   # the colorScheme pair and schemes again, in the repo's format
  wt_write_live
  echo "pulled live $THEME profile and schemes from $WT_LIVE into $ROOT"
}

app_push() {
  wt_theme
  local rc=0
  wt_compare live-part "$WT_REPO" || rc=$?
  [[ $rc -ne 4 ]] || exit 1
  if [[ $rc -eq 1 ]] && ! wt_live_unchanged; then
    echo "live $THEME profile or schemes in settings.json have changes that are not in $WT_REPO_REL." >&2
    echo "Save your palette.json edits elsewhere, run git checkout themes/$THEME/palette.json, pull $THEME, re-apply them, push $THEME." >&2
    exit 1
  fi
  wt_tool build "$THEME"
  wt_write_live
  echo "pushed $THEME to $WT_LIVE (Windows Terminal reloads it automatically)"
}
