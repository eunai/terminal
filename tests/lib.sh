# Shared helpers for the test suite. Sourced by tests/*.test.sh; run them with tests/run.sh.
# Every test works on a temporary copy of the repo with HOME pointing at a temporary folder,
# so nothing here reads or writes the real iTerm2 DynamicProfiles folder or Windows Terminal's settings.json.

set -uo pipefail

REAL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REAL_ROOT/tools/python.sh"   # python3 where only python or py exists; LF output on Windows
REAL_HOME="$HOME"
TMP_BASE="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/terminal-tests.XXXXXX")" && pwd -P)"
trap 'rm -rf "$TMP_BASE"' EXIT

PASSED=0
FAILED=0
SKIPPED=0
CURRENT=""

# sandbox: fresh repo copy in $ROOT (its own git repo, one commit) and an empty $HOME.
sandbox() {
  local dir; dir="$(mktemp -d "$TMP_BASE/sandbox.XXXXXX")"
  ROOT="$dir/repo"
  mkdir -p "$ROOT" "$dir/home"
  (cd "$REAL_ROOT" && tar --exclude ./.git --exclude ./tests --exclude '*/__pycache__' -cf - .) | tar -xf - -C "$ROOT"
  git -C "$ROOT" init -q
  git -C "$ROOT" config core.symlinks true   # Git for Windows may set it false system-wide; links here are real (MSYS below)
  git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid add -A
  git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid commit -qm sandbox
  export HOME="$dir/home"
  [[ "$HOME" != "$REAL_HOME" ]] || { echo "refusing to run with the real HOME" >&2; exit 1; }
  export MSYS="${MSYS:+$MSYS }winsymlinks:nativestrict"   # Git Bash: ln -s makes a real link or fails, never a copy
  export TERMINAL_APP=iterm2   # tests of Windows Terminal set TERMINAL_APP=windows-terminal per command
  LIVE_DIR="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
  export LOCALAPPDATA="$HOME/AppData/Local"   # Windows Terminal's settings.json lives under it
  WT_SETTINGS="$LOCALAPPDATA/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState/settings.json"
}

# link_home: the symlinks and git hooks setting install.sh would make, inside the sandbox.
link_home() {
  mkdir -p "$HOME/.config" "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch"
  ln -s "$ROOT/bash/bash_profile" "$HOME/.bash_profile"
  ln -s "$ROOT/bash/bashrc" "$HOME/.bashrc"
  ln -s "$ROOT/themes/phosphor/starship.toml" "$HOME/.config/starship.toml"
  mkdir -p "$HOME/.claude/themes" && ln -s "$ROOT/claude-code/terminal.json" "$HOME/.claude/themes/terminal.json"
  ln -s "$ROOT/auto-swatches/hex_sgr.py" "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py"
  git -C "$ROOT" config core.hooksPath githooks
}

# json_get FILE EXPR: print a Python expression over the first profile `p` (or the whole document `d`).
# Files are UTF-8 with LF; Python on Windows would read cp1252 and write CRLF unless told.
json_get() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); p=d["Profiles"][0] if "Profiles" in d else d; print(eval(sys.argv[2]))' "$1" "$2"
}

# json_edit FILE STATEMENT: run a Python statement over the profile `p` (or document `d`) and save.
json_edit() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); p=d["Profiles"][0] if "Profiles" in d else d; exec(sys.argv[2]); open(sys.argv[1], "w", encoding="utf-8", newline="\n").write(json.dumps(d, indent=2)+"\n")' "$1" "$2"
}

fail() { echo "    FAIL: $*"; FAILED_THIS=1; }

# on_windows: true in Git Bash (or another MSYS or Cygwin shell) on Windows.
on_windows() { case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) return 0 ;; esac; return 1; }

# skip REASON: end the current test as skipped; run_tests prints the reason.
skip() { printf '%s' "$*" >"$TMP_BASE/skip-reason"; exit 99; }

# native_path PATH: PATH as a native Windows program (python.exe) prints it; unchanged elsewhere.
native_path() { if on_windows; then cygpath -w "$1"; else printf '%s\n' "$1"; fi; }

assert_eq() { [[ "$1" == "$2" ]] || fail "${3:-values differ}: expected [$2], got [$1]"; }
assert_contains() { [[ "$1" == *"$2"* ]] || fail "${3:-missing text}: [$2] not in output:"$'\n'"$1"; }
assert_not_contains() { [[ "$1" != *"$2"* ]] || fail "${3:-unexpected text}: [$2] in output:"$'\n'"$1"; }
assert_same_file() { cmp -s "$1" "$2" || fail "${3:-files differ}: $1 vs $2"; }
assert_status() { [[ "$1" == "$2" ]] || fail "${3:-exit status}: expected $2, got $1"; }

# Each test is a function named test_*; run_tests calls them in name order, each in a subshell.
run_tests() {
  local t rc
  for t in $(declare -F | awk '{print $3}' | grep '^test_'); do
    if [[ -n "${ONLY:-}" && "$t" != *"$ONLY"* ]]; then continue; fi
    ( FAILED_THIS=0; "$t"; exit "$FAILED_THIS" ); rc=$?
    if [[ $rc -eq 0 ]]; then
      echo "  ok    ${t#test_}"; PASSED=$((PASSED + 1))
    elif [[ $rc -eq 99 ]]; then
      echo "  skip  ${t#test_}: $(cat "$TMP_BASE/skip-reason")"; SKIPPED=$((SKIPPED + 1))
    else
      echo "  FAIL  ${t#test_}"; FAILED=$((FAILED + 1))
    fi
  done
  echo "$(basename "$0"): $PASSED passed, $FAILED failed, $SKIPPED skipped"
  [[ $FAILED -eq 0 ]]
}
