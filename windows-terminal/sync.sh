# Windows Terminal's part of ./sync.sh: keeps each theme's profile and color schemes inside Windows
# Terminal's settings.json in step with windows-terminal/<theme>/profile.json. settings.json stays a
# real file (Windows Terminal does not reload Settings edits through a link) and holds the person's
# other profiles, schemes and global settings, which a push leaves as they are.
# Sourced by ./sync.sh, which sets ROOT, and THEME and PALETTE before each call; not run on its own.
#   app_links    status lines for Windows Terminal's own symlinks (none)
#   app_status   status lines for THEME: live profile and schemes, palette
#   app_pull     not built yet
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

# wt_theme: point WT_LIVE, WT_REPO_REL and WT_REPO at THEME. The Theme module names the live file.
wt_theme() {
  WT_LIVE="$(wt_tool live "$THEME")"
  WT_REPO_REL="windows-terminal/$THEME/profile.json"
  WT_REPO="$ROOT/$WT_REPO_REL"
}

# wt_compare <build.py command> <file>: run a command that writes a temporary file, then compare it
# with <file>. Exit 0 same, 1 different, 3 when the command finds nothing to write.
wt_compare() {
  local tmp rc=0; tmp="$(mktemp)"
  wt_tool "$1" "$THEME" "$tmp" || rc=$?
  if [[ $rc -eq 0 ]]; then wt_tool same "$tmp" "$2" || rc=1; fi
  rm -f "$tmp"
  return $rc
}

app_links() { :; }

app_status() {
  wt_theme
  local rc=0
  wt_compare live-part "$WT_REPO" || rc=$?
  case $rc in
    0) echo "  ok       live $THEME profile and schemes in settings.json match $WT_REPO_REL" ;;
    3) echo "  MISSING  live $THEME profile or schemes in settings.json (run ./sync.sh push $THEME)" ;;
    *) echo "  DIFFERS  live $THEME profile or schemes in settings.json differ from $WT_REPO_REL" ;;
  esac
  if wt_compare build "$WT_REPO"; then
    echo "  ok       palette.json matches $WT_REPO_REL"
  else
    echo "  DIFFERS  palette.json has unpushed edits -> ./sync.sh push $THEME"
  fi
}

app_pull() {
  echo "./sync.sh pull is not available for Windows Terminal yet; Settings edits stay in settings.json." >&2
  exit 1
}

app_push() {
  wt_theme
  wt_tool build "$THEME"
  wt_tool push "$THEME"
  echo "pushed $THEME to $WT_LIVE (Windows Terminal reloads it automatically)"
}
