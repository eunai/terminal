#!/usr/bin/env bash
# The setup is for macOS with iTerm2 only: install.sh and sync.sh refuse other platforms, an old
# TERMINAL_APP setting changes nothing, and no tool or current document names the Windows setup that
# v1.0.1 was the last version to carry. This file names those terms, so the check skips it.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# stand_ins PLATFORM: stand-ins on STUBS for uname (it reports PLATFORM) and for every outside tool
# install.sh would call; each call to an outside tool is logged in CALLS.
stand_ins() {
  STUBS="$HOME/../stubs" CALLS="$HOME/../calls"
  mkdir -p "$STUBS"; : >"$CALLS"
  export CALLS
  printf '#!/usr/bin/env bash\necho "%s"\n' "$1" >"$STUBS/uname"
  local c
  for c in brew defaults launchctl sudo chsh dscl curl winget reg powershell.exe; do
    printf '#!/usr/bin/env bash\necho "%s $*" >>"$CALLS"\n' "$c" >"$STUBS/$c"
  done
  chmod +x "$STUBS"/*
}

# refuses COMMAND...: run COMMAND on every platform that is not macOS and check that it stops with
# the message and the usage-error status, and changes nothing in HOME or the repo. BASE_PATH, when
# set, replaces PATH behind the stand-ins.
refuses() {
  local platform out rc
  for platform in Linux MINGW64_NT-10.0-26100 MSYS_NT-10.0-26100 CYGWIN_NT-10.0-26100; do
    sandbox; stand_ins "$platform"
    out="$(env -u TERMINAL_APP PATH="$STUBS:${BASE_PATH:-$PATH}" "$ROOT/$@" 2>&1)"; rc=$?
    assert_status "$rc" 2 "$* on $platform"
    assert_contains "$out" "macOS with iTerm2" "$* on $platform: message"
    assert_contains "$out" "v1.0.1 is the last version with Windows support" "$* on $platform: message"
    assert_eq "$(find "$HOME" -mindepth 1)" "" "$* on $platform: files written into HOME"
    assert_eq "$(git -C "$ROOT" status --porcelain)" "" "$* on $platform: repo changed"
    assert_eq "$(cat "$CALLS")" "" "$* on $platform: tools called"
  done
}

test_install_refuses_a_platform_that_is_not_macos() { refuses install.sh; }
test_sync_push_refuses_a_platform_that_is_not_macos() { refuses sync.sh push node; }
test_sync_status_refuses_a_platform_that_is_not_macos() { refuses sync.sh status; }

# The platform check comes before the tool, so it also refuses where uv was never installed.
test_install_and_sync_refuse_a_platform_that_is_not_macos_without_uv() {
  local BASE_PATH; BASE_PATH="$(path_without uv uvx)"
  refuses install.sh
  refuses sync.sh status
  refuses sync.sh push node
}

test_terminal_app_has_no_effect_on_sync() {
  sandbox; link_home
  "$ROOT/sync.sh" push node >/dev/null || fail "push failed"
  local plain value; plain="$(env -u TERMINAL_APP "$ROOT/sync.sh" status)"
  assert_contains "$plain" "ok       live node.json matches iterm2/node/profile.json" "status without TERMINAL_APP"
  for value in iterm2 windows-terminal nope ""; do
    assert_eq "$(TERMINAL_APP="$value" "$ROOT/sync.sh" status)" "$plain" "status with TERMINAL_APP=$value"
  done
  local out; out="$(TERMINAL_APP=windows-terminal "$ROOT/sync.sh" push sprite 2>&1)" || fail "push with TERMINAL_APP=windows-terminal failed: $out"
  assert_same_file "$LIVE_DIR/sprite.json" "$ROOT/iterm2/sprite/profile.json" "push with TERMINAL_APP=windows-terminal acts on iTerm2"
}

# The records keep their Windows text as history: research, the decisions log and the released
# sections of the changelog. Everything else that git tracks is checked, the tests among them.
WINDOWS_TERMS='windows[ -]?terminal|git bash|WT_|LOCALAPPDATA|MSYS|MINGW|cygpath|cygwin|winget|powershell|py -3|TERMINAL_APP|python\.sh|on_windows|native_path'

test_no_tool_or_current_document_names_the_windows_setup() {
  local hits
  hits="$(git -C "$REAL_ROOT" grep -nIiE "$WINDOWS_TERMS" -- . \
    ':!docs/research/' ':!docs/decisions.md' ':!CHANGELOG.md' ':!tests/macos-only.test.sh')"
  assert_eq "$hits" "" "Windows terms outside the records"
  hits="$(sed -n '/^## \[Unreleased\]/,/^## \[[0-9]/p' "$REAL_ROOT/CHANGELOG.md" | grep -niE "$WINDOWS_TERMS")"
  assert_eq "$hits" "" "Windows terms in the Unreleased section of CHANGELOG.md"
  [[ ! -e "$REAL_ROOT/windows-terminal" ]] || fail "windows-terminal/ is still in the repo"
}

run_tests
