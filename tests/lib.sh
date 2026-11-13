# Shared helpers for the test suite. Sourced by tests/*.test.sh; run them with tests/run.sh.
# Every test works on a temporary copy of the repo with HOME pointing at a temporary folder,
# so nothing here reads or writes the real iTerm2 DynamicProfiles folder.

set -uo pipefail

REAL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAL_HOME="$HOME"
TMP_BASE="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/terminal-tests.XXXXXX")" && pwd -P)"
trap 'rm -rf "$TMP_BASE"' EXIT

# The tool runs through uv. Point uv at the real cache and managed Pythons and at one environment
# for this test file, all outside every temporary HOME, so a sandbox needs no new environment and no
# network: uv only reinstalls the project's own editable package for each sandbox copy.
if command -v uv >/dev/null 2>&1; then
  export UV_CACHE_DIR="${UV_CACHE_DIR:-$(uv cache dir)}"
  export UV_PYTHON_INSTALL_DIR="${UV_PYTHON_INSTALL_DIR:-$(uv python dir)}"
  export UV_PROJECT_ENVIRONMENT="$TMP_BASE/venv"
fi

# Git reads none of the person's own settings: no global or system config, so a global setting
# (commit signing, a hooks path) cannot change a test.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

# Programs that change the Mac answer from stand-ins that refuse, first on PATH for every test of
# the file, before any test runs: no test reaches the real ones, even through a command that would
# call them by name. Each call is logged to $STAND_IN_CALLS. sandbox puts its defaults stand-in,
# which serves the fixture, in front of these.
GUARDED_PROGRAMS=(brew sudo chsh dscl launchctl defaults)
STAND_IN_CALLS="$TMP_BASE/stand-in-calls"
mkdir -p "$TMP_BASE/stand-ins" && : >"$STAND_IN_CALLS"
for _program in "${GUARDED_PROGRAMS[@]}"; do
  cat >"$TMP_BASE/stand-ins/$_program" <<STUB
#!/usr/bin/env bash
echo "$_program \$*" >>"$STAND_IN_CALLS"
echo "$_program stand-in: refused: \$*" >&2
exit 1
STUB
  chmod +x "$TMP_BASE/stand-ins/$_program"
done
unset _program
export PATH="$TMP_BASE/stand-ins:$PATH" STAND_IN_CALLS

PASSED=0
FAILED=0
CURRENT=""

# sandbox: fresh repo copy in $ROOT (its own git repo, one commit) and an empty $HOME.
# The commit holds every copied file: the copy's git reads no global ignore file (core.excludesFile
# is /dev/null in the copy), so a local file that only the person's global ignore hides, such as
# .claude/settings.local.json, is committed and cannot show as untracked in a test.
sandbox() {
  local dir; dir="$(mktemp -d "$TMP_BASE/sandbox.XXXXXX")"
  ROOT="$dir/repo"
  mkdir -p "$ROOT" "$dir/home"
  (cd "$REAL_ROOT" && tar --exclude ./.git --exclude ./.venv --exclude ./tests --exclude '*/__pycache__' -cf - .) | tar -xf - -C "$ROOT"
  git -C "$ROOT" init -q
  git -C "$ROOT" config core.excludesFile /dev/null
  git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid add -A
  git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid commit -qm sandbox
  export HOME="$dir/home"
  [[ "$HOME" != "$REAL_HOME" ]] || { echo "refusing to run with the real HOME" >&2; exit 1; }
  LIVE_DIR="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
  defaults_stand_in "$dir"
}

# defaults_stand_in DIR: a stand-in for macOS's defaults program, first on PATH, so no test reads or
# writes the real iTerm2 preferences. `defaults export com.googlecode.iterm2 -` prints $ITERM2_PREFS
# (a copy of tests/fixtures/iterm2-preferences.plist that a test may edit or delete); every other call
# fails. Each call is logged in $DEFAULTS_CALLS.
defaults_stand_in() {
  export ITERM2_PREFS="$1/iterm2-preferences.plist" DEFAULTS_CALLS="$1/defaults-calls"
  cp "$REAL_ROOT/tests/fixtures/iterm2-preferences.plist" "$ITERM2_PREFS"
  : >"$DEFAULTS_CALLS"
  mkdir -p "$1/bin"
  cat >"$1/bin/defaults" <<'STUB'
#!/usr/bin/env bash
echo "defaults $*" >>"$DEFAULTS_CALLS"
if [[ $# -eq 3 && "$1" == export && "$2" == com.googlecode.iterm2 && "$3" == - && -f "$ITERM2_PREFS" ]]; then
  cat "$ITERM2_PREFS"
  exit 0
fi
echo "defaults stand-in: refused: $*" >&2
exit 1
STUB
  chmod +x "$1/bin/defaults"
  export PATH="$1/bin:$PATH"
}

# prefs_edit STATEMENT: run a Python statement over the stand-in's preferences `d` (plistlib) and save.
prefs_edit() {
  python3 -I -c 'import plistlib,sys; f=sys.argv[1]; d=plistlib.load(open(f,"rb")); exec(sys.argv[2]); open(f,"wb").write(plistlib.dumps(d))' "$ITERM2_PREFS" "$1"
}

# link_home: the symlinks and the git hooks setting of a finished setup (docs/manual-setup.md), inside the sandbox.
link_home() {
  mkdir -p "$HOME/.config" "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch"
  ln -s "$ROOT/bash/bash_profile" "$HOME/.bash_profile"
  ln -s "$ROOT/bash/bashrc" "$HOME/.bashrc"
  ln -s "$ROOT/themes/node/starship.toml" "$HOME/.config/starship.toml"
  mkdir -p "$HOME/.claude/themes" && ln -s "$ROOT/claude-code/terminal.json" "$HOME/.claude/themes/terminal.json"
  ln -s "$ROOT/auto-swatches/hex_sgr.py" "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py"
  git -C "$ROOT" config core.hooksPath githooks
}

# tool ARGS...: run the tool itself, terminal-themes, from the sandbox copy.
tool() { uv run --quiet --frozen --project "$ROOT" terminal-themes "$@"; }

# path_without NAME...: print PATH with each folder that holds one of the NAMEs replaced by a folder
# of links to the rest of its programs, so the NAMEs are missing and everything else stays.
path_without() {
  local dir f n=0 out="" copy name hit
  local -a dirs
  IFS=: read -ra dirs <<<"$PATH"
  for dir in "${dirs[@]}"; do
    hit=0
    for name in "$@"; do [[ -e "$dir/$name" ]] && hit=1; done
    if [[ $hit -eq 1 ]]; then
      n=$((n + 1)); copy="$TMP_BASE/path-without.$n"
      rm -rf "$copy"; mkdir -p "$copy"
      for f in "$dir"/*; do
        hit=0
        for name in "$@"; do [[ "${f##*/}" == "$name" ]] && hit=1; done
        [[ $hit -eq 1 ]] || ln -s "$f" "$copy/"
      done
      dir="$copy"
    fi
    out+="${out:+:}$dir"
  done
  echo "$out"
}

# json_get FILE EXPR: print a Python expression over the first profile `p` (or the whole document `d`).
# Files are UTF-8 with LF.
json_get() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); p=d["Profiles"][0] if "Profiles" in d else d; print(eval(sys.argv[2]))' "$1" "$2"
}

# json_edit FILE STATEMENT: run a Python statement over the profile `p` (or document `d`) and save.
json_edit() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); p=d["Profiles"][0] if "Profiles" in d else d; exec(sys.argv[2]); open(sys.argv[1], "w", encoding="utf-8", newline="\n").write(json.dumps(d, indent=2)+"\n")' "$1" "$2"
}

fail() { echo "    FAIL: $*"; FAILED_THIS=1; }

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
    else
      echo "  FAIL  ${t#test_}"; FAILED=$((FAILED + 1))
    fi
  done
  echo "$(basename "$0"): $PASSED passed, $FAILED failed"
  [[ $FAILED -eq 0 ]]
}
