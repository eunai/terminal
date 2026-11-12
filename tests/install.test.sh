#!/usr/bin/env bash
# install.sh on a sandbox copy. The macOS tools it calls (brew, defaults, launchctl, sudo, chsh, dscl,
# curl) are stand-ins on PATH that log their calls; the links and the live profiles land in the sandbox HOME.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

test_install_keeps_its_macos_steps() {
  sandbox; install_stand_ins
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
  sandbox; install_stand_ins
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
  sandbox; install_stand_ins
  local value out
  for value in githooks "$ROOT/githooks"; do
    git -C "$ROOT" config core.hooksPath "$value"
    out="$(run_install)" || fail "install failed: $out"
    assert_eq "$(git -C "$ROOT" config core.hooksPath)" "$value" "core.hooksPath kept"
    assert_not_contains "$out" "set core.hooksPath" "install with core.hooksPath=$value"
  done
}

test_install_sets_git_hooks_set_to_another_folder() {
  sandbox; install_stand_ins
  mkdir -p "$ROOT/other"
  git -C "$ROOT" config core.hooksPath "$ROOT/other"
  local out; out="$(run_install)" || fail "install failed: $out"
  assert_eq "$(git -C "$ROOT" config core.hooksPath)" "githooks" "core.hooksPath"
  assert_contains "$out" "set core.hooksPath to githooks" "install output"
}

# install.sh is the bootstrap: it runs on the Bash that macOS ships and hands over to the tool.
test_install_runs_under_the_bash_macos_ships_and_hands_over_to_the_tool() {
  sandbox; install_stand_ins
  printf '#!/usr/bin/env bash\necho "uv $*" >>"$CALLS"\n' >"$STUBS/uv"; chmod +x "$STUBS/uv"
  local out; out="$(PATH="$STUBS:$PATH" /bin/bash "$ROOT/install.sh" 2>&1)" || fail "install under /bin/bash failed: $out"
  assert_contains "$(/bin/bash --version | head -1)" "version 3." "/bin/bash is the Bash macOS ships"
  assert_contains "$(cat "$CALLS")" "terminal-themes install" "hand-over to the tool"
  assert_not_contains "$out" "bad substitution" "Bash 3.2 syntax"
}

test_install_asks_homebrew_for_uv_when_uv_is_missing() {
  sandbox; install_stand_ins
  # The brew stand-in installs a uv stand-in, as brew install uv would put uv on PATH.
  cat >"$STUBS/brew" <<'STUB'
#!/usr/bin/env bash
echo "brew $*" >>"$CALLS"
if [[ "$*" == "install uv" ]]; then
  printf '#!/usr/bin/env bash\necho "uv $*" >>"$CALLS"\n' >"$(dirname "$0")/uv"; chmod +x "$(dirname "$0")/uv"
fi
STUB
  local out; out="$(PATH="$STUBS:$(path_without uv uvx)" "$ROOT/install.sh" 2>&1)" || fail "install failed: $out"
  assert_eq "$(grep -nE '^(brew install uv|uv )' "$CALLS" | cut -d' ' -f1-2)" "1:brew install"$'\n'"2:uv run" "brew install uv, then the hand-over"
  assert_contains "$(cat "$CALLS")" "terminal-themes install" "hand-over to the tool"
}

test_install_without_homebrew_names_it_and_changes_nothing() {
  sandbox; install_stand_ins
  rm "$STUBS/brew"
  local out rc; out="$(PATH="$STUBS:$(path_without uv uvx brew)" "$ROOT/install.sh" 2>&1)"; rc=$?
  [[ $rc -ne 0 ]] || fail "exit status 0"
  assert_contains "$out" "needs Homebrew" "message names Homebrew as the prerequisite"
  assert_not_contains "$out" "==> " "stops before the first step"
  assert_eq "$(cat "$CALLS")" "" "tools called"
  assert_eq "$(find "$HOME" -mindepth 1)" "" "files written into HOME"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo changed"
}

run_tests
