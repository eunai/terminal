#!/usr/bin/env bash
# install.sh on a sandbox copy. The macOS tools it calls (brew, defaults, launchctl, sudo, chsh, dscl,
# curl) are stand-ins on PATH that log their calls; the links and the live profiles land in the sandbox HOME.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# stand_ins: CALLS logs every stand-in call.
stand_ins() {
  STUBS="$HOME/../stubs" CALLS="$HOME/../calls"
  mkdir -p "$STUBS"; : >"$CALLS"
  export CALLS
  local c
  for c in brew defaults launchctl sudo chsh dscl curl; do
    printf '#!/usr/bin/env bash\necho "%s $*" >>"$CALLS"\n' "$c" >"$STUBS/$c"
  done
  chmod +x "$STUBS"/*
}

run_install() { PATH="$STUBS:$PATH" "$ROOT/install.sh" 2>&1; }

test_install_keeps_its_macos_steps() {
  sandbox; stand_ins
  local out; out="$(run_install)" || fail "install failed: $out"
  assert_contains "$(cat "$CALLS")" "brew list --formula starship" "Homebrew step"
  assert_contains "$(cat "$CALLS")" "defaults write com.googlecode.iterm2 Default Bookmark Guid -string 66417556-39F6-45DE-AB0B-B4DB2A94DB55" "default profile"
  assert_eq "$(readlink "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py")" "$ROOT/auto-swatches/hex_sgr.py" "AutoLaunch link"
  local t
  for t in "$ROOT"/themes/*/; do
    t="$(basename "$t")"
    assert_same_file "$LIVE_DIR/$t.json" "$ROOT/iterm2/$t/profile.json" "$t pushed to iTerm2"
  done
}

test_install_links_into_the_repo_and_sets_git_hooks() {
  sandbox; stand_ins
  local out; out="$(run_install)" || fail "install failed: $out"
  local link target
  while read -r link target; do
    [[ -L "$HOME/$link" ]] || fail "$link is not a symlink"
    assert_eq "$(readlink "$HOME/$link")" "$ROOT/$target" "$link target"
  done <<'EOF'
.bash_profile bash/bash_profile
.bashrc bash/bashrc
.config/starship.toml themes/phosphor/starship.toml
.claude/themes/terminal.json claude-code/terminal.json
EOF
  assert_eq "$(git -C "$ROOT" config core.hooksPath)" "githooks" "git hooks"
}

test_install_keeps_git_hooks_set_as_a_relative_or_an_absolute_path() {
  sandbox; stand_ins
  local value out
  for value in githooks "$ROOT/githooks"; do
    git -C "$ROOT" config core.hooksPath "$value"
    out="$(run_install)" || fail "install failed: $out"
    assert_eq "$(git -C "$ROOT" config core.hooksPath)" "$value" "core.hooksPath kept"
    assert_not_contains "$out" "set core.hooksPath" "install with core.hooksPath=$value"
  done
}

test_install_sets_git_hooks_set_to_another_folder() {
  sandbox; stand_ins
  mkdir -p "$ROOT/other"
  git -C "$ROOT" config core.hooksPath "$ROOT/other"
  local out; out="$(run_install)" || fail "install failed: $out"
  assert_eq "$(git -C "$ROOT" config core.hooksPath)" "githooks" "core.hooksPath"
  assert_contains "$out" "set core.hooksPath to githooks" "install output"
}

run_tests
