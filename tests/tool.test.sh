#!/usr/bin/env bash
# The tool itself, terminal-themes, run through uv from the sandbox copy: its help, and the two Python
# files that documents call directly, which start the tool and print what its subcommands print.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

test_help_lists_the_subcommands() {
  sandbox
  local out cmd; out="$(tool --help)" || fail "terminal-themes --help failed: $out"
  for cmd in status pull push contrast build; do
    assert_contains "$out" "$cmd" "subcommand $cmd in the help"
  done
  assert_not_contains "$out" "install" "the help names no installer"
  # --help, so that a tool that still had the subcommand would print its help, not run it.
  out="$(tool install --help 2>&1)" && fail "the install subcommand exists: $out"
  assert_contains "$out" "invalid choice: 'install'" "install is not a subcommand"
  for cmd in status pull push contrast build; do
    out="$(tool "$cmd" --help)" || fail "terminal-themes $cmd --help failed: $out"
    assert_contains "$out" "usage: terminal-themes $cmd" "$cmd help"
  done
}

test_sync_subcommands_read_a_theme_as_sync_sh_does() {
  sandbox
  local cmd out rc
  for cmd in status pull push; do
    out="$(tool "$cmd" nerd 2>&1)"; rc=$?
    assert_status "$rc" 2 "$cmd nerd"
    assert_eq "$out" "unknown theme: nerd"$'\n'"usage: terminal-themes {status|pull|push} [theme]"$'\n'"       terminal-themes reference"$'\n'"themes: node phosphor sakura sprite suramar" "$cmd nerd output"
  done
  assert_eq "$(ls "$LIVE_DIR" 2>/dev/null)" "" "nothing written"
  tool push >/dev/null || fail "push without theme failed"
  assert_eq "$(ls "$LIVE_DIR")" "sprite.json" "push without theme acts on sprite"
}

test_contrast_file_prints_what_the_contrast_subcommand_prints() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null || fail "push node failed"
  local t direct sub rc_direct rc_sub
  for t in sprite node phosphor suramar sakura nerd; do
    direct="$(python3 -I "$ROOT/tools/contrast.py" "$t" 2>&1)"; rc_direct=$?
    sub="$(tool contrast "$t" 2>&1)"; rc_sub=$?
    assert_eq "$sub" "$direct" "contrast $t output"
    assert_status "$rc_sub" "$rc_direct" "contrast $t exit status"
  done
  assert_contains "$(python3 -I "$ROOT/tools/contrast.py" node)" "== NODE palette  background " "direct call grades"
}

test_build_file_prints_what_the_build_subcommand_prints() {
  sandbox
  local direct sub rc_direct rc_sub args
  for args in "build" "build node" "extract suramar" "live phosphor" "build nerd"; do
    # shellcheck disable=SC2086
    direct="$(python3 -I "$ROOT/iterm2/build.py" $args 2>&1)"; rc_direct=$?
    # shellcheck disable=SC2086
    sub="$(tool build $args 2>&1)"; rc_sub=$?
    assert_eq "$sub" "$direct" "build $args output"
    assert_status "$rc_sub" "$rc_direct" "build $args exit status"
  done
  assert_eq "$(python3 -I "$ROOT/iterm2/build.py" live phosphor)" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/phosphor.json" "live path"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "build and extract changed committed files"
}

run_tests
