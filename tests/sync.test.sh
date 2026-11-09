#!/usr/bin/env bash
# Seam 1: sync.sh (and the build tool behind it) against a temporary HOME on a copy of the repo.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

test_build_leaves_committed_files_unchanged() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null || fail "push failed"
  for t in "$ROOT"/themes/*/; do "$ROOT/sync.sh" push "$(basename "$t")" >/dev/null || fail "push $t"; done
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "build changed committed files"
}

test_build_tool_without_theme_acts_on_sprite() {
  sandbox
  python3 -I "$ROOT/iterm2/build.py" build >/dev/null || fail "build without theme failed"
  python3 -I "$ROOT/iterm2/build.py" extract >/dev/null || fail "extract without theme failed"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "build and extract without theme changed committed files"
}

test_push_without_theme_acts_on_sprite_only() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null || fail "push failed"
  assert_eq "$(ls "$LIVE_DIR")" "sprite.json" "live files after push"
}

test_status_without_theme_reports_every_theme_and_all_ok_after_push() {
  sandbox; link_home
  local t out
  for t in "$ROOT"/themes/*/; do "$ROOT/sync.sh" push "$(basename "$t")" >/dev/null || fail "push $t"; done
  out="$("$ROOT/sync.sh" status)"
  for t in "$ROOT"/themes/*/; do
    t="$(basename "$t")"
    assert_contains "$out" "$(tr '[:lower:]' '[:upper:]' <<<"$t"):" "theme heading"
    assert_contains "$out" "live $t.json matches" "live line for $t"
  done
  local bad; bad="$(grep -vE '^[a-zA-Z].*:$|^  ok ' <<<"$out")"
  assert_eq "$bad" "" "non-ok status lines"
}

test_status_reports_broken_symlinks() {
  sandbox
  mkdir -p "$HOME/.config" && ln -s "$ROOT/themes/sprite/starship.toml" "$HOME/.config/starship.toml"
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "BROKEN   $HOME/.config/starship.toml (expected symlink to $ROOT/themes/phosphor/starship.toml" "stale starship link"
  assert_contains "$out" "BROKEN   $HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py (expected symlink to $ROOT/auto-swatches/hex_sgr.py" "auto-swatches link"
  assert_contains "$out" "BROKEN   $HOME/.claude/themes/terminal.json (expected symlink to $ROOT/claude-code/terminal.json" "Claude Code theme link"
}

test_status_shows_the_claude_code_theme_link_ok() {
  sandbox; link_home
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "ok       $HOME/.claude/themes/terminal.json -> $ROOT/claude-code/terminal.json" "Claude Code theme link"
}

test_install_links_the_claude_code_theme() {
  sandbox
  grep -qF 'link "$ROOT/claude-code/terminal.json" "$HOME/.claude/themes/terminal.json"' "$ROOT/install.sh" ||
    fail "install.sh does not link the Claude Code theme"
}

test_claude_code_theme_is_dark_daltonized_with_ansi_overrides_only() {
  sandbox
  local out
  out="$(python3 -I -c '
import json, sys
names = {c + b for c in ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white") for b in ("", "Bright")}
d = json.load(open(sys.argv[1]))
print("base", d.get("base"))
print("overrides", len(d.get("overrides", {})))
for token, color in d.get("overrides", {}).items():
    if not (isinstance(color, str) and color.startswith("ansi:") and color[5:] in names):
        print("not ansi:", token, color)
' "$ROOT/claude-code/terminal.json" 2>&1)" || fail "theme file is not valid JSON: $out"
  assert_contains "$out" "base dark-daltonized" "base preset"
  assert_not_contains "$out" "overrides 0" "theme has overrides"
  assert_not_contains "$out" "not ansi:" "every override is an ansi: color"
}

test_claude_code_sent_message_band_is_ansi_black() {
  sandbox
  local band
  band="$(python3 -I -c '
import json, sys
print(json.load(open(sys.argv[1])).get("overrides", {}).get("userMessageBackground"))
' "$ROOT/claude-code/terminal.json")"
  assert_eq "$band" "ansi:black" "userMessageBackground (unset falls back to the base gray)"
}

test_status_reports_missing_git_hooks() {
  sandbox
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "MISSING  core.hooksPath is not githooks (run ./install.sh)" "hooks line"
}

# Git worktree tools set core.hooksPath to the absolute path; both forms name the same folder.
test_status_accepts_git_hooks_set_as_a_relative_or_an_absolute_path() {
  sandbox
  local value stored
  for value in githooks "$ROOT/githooks" "$ROOT/bash/../githooks/"; do
    git -C "$ROOT" config core.hooksPath "$value"
    stored="$(git -C "$ROOT" config core.hooksPath)"   # Git for Windows may store /c/... as C:/...
    assert_contains "$("$ROOT/sync.sh" status)" "ok       core.hooksPath -> $stored" "core.hooksPath=$value"
  done
}

test_status_reports_git_hooks_set_to_another_folder_as_missing() {
  sandbox
  local value
  mkdir -p "$ROOT/other"
  for value in other "$ROOT/other" "$HOME/githooks"; do
    git -C "$ROOT" config core.hooksPath "$value"
    assert_contains "$("$ROOT/sync.sh" status)" "MISSING  core.hooksPath is not githooks (run ./install.sh)" "core.hooksPath=$value"
  done
}

test_palette_edit_shows_as_unpushed() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null
  json_edit "$ROOT/themes/sprite/palette.json" 'd["light"]["Ansi 1 Color"] = "#123456"'
  local out; out="$("$ROOT/sync.sh" status sprite)"
  assert_contains "$out" "DIFFERS  palette.json has unpushed edits -> ./sync.sh push sprite"
}

test_live_edit_asks_for_pull_and_push_refuses() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null
  json_edit "$LIVE_DIR/sprite.json" 'p["Blur Radius"] = 9'
  local out; out="$("$ROOT/sync.sh" status sprite)"
  assert_contains "$out" "DIFFERS  live sprite.json changed (edited in iTerm2 Settings?) -> ./sync.sh pull sprite"
  "$ROOT/sync.sh" push sprite >/dev/null 2>&1
  assert_status $? 1 "push over a Settings edit"
  assert_eq "$(json_get "$LIVE_DIR/sprite.json" 'p["Blur Radius"]')" "9" "live edit kept"
}

test_pull_brings_back_a_settings_edit() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null
  json_edit "$LIVE_DIR/sprite.json" 'p["Blur Radius"] = 9; p["Background Color (Light)"]["Red Component"] = 0.0'
  "$ROOT/sync.sh" pull >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/iterm2/sprite/profile.json" 'p["Blur Radius"]')" "9" "repo profile"
  assert_eq "$(json_get "$ROOT/themes/sprite/palette.json" 'd["light"]["Background Color"]')" "#00CFC2" "palette"
}

test_pull_drops_a_parent_guid_iterm2_wrote_and_keeps_the_parent_name() {
  sandbox
  "$ROOT/sync.sh" push sprite >/dev/null
  json_edit "$LIVE_DIR/sprite.json" 'p["Dynamic Profile Parent GUID"] = "24320A82-0000-0000-0000-000000000000"; p.pop("Dynamic Profile Parent Name")'
  "$ROOT/sync.sh" pull sprite >/dev/null || fail "pull failed"
  local f
  for f in "$ROOT/iterm2/sprite/profile.json" "$LIVE_DIR/sprite.json"; do
    assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID in $f"
    assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent named in $f"
  done
}

test_trigger_edit_in_one_theme_comes_back_and_reaches_every_theme() {
  sandbox
  local t
  for t in "$ROOT"/themes/*/; do "$ROOT/sync.sh" push "$(basename "$t")" >/dev/null; done
  json_edit "$LIVE_DIR/sprite.json" 'p["Triggers"][0]["disabled"] = True'
  "$ROOT/sync.sh" pull sprite >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/auto-swatches/triggers.json" 'd["Triggers"][0]["disabled"]')" "True" "shared source"
  for t in "$ROOT"/themes/*/; do
    t="$(basename "$t")"
    "$ROOT/sync.sh" push "$t" >/dev/null || fail "push $t"
    assert_eq "$(json_get "$LIVE_DIR/$t.json" 'p["Triggers"][0]["disabled"]')" "True" "$t live profile"
  done
}

test_every_profile_holds_the_same_eight_triggers() {
  sandbox
  local t first=""
  for t in "$ROOT"/iterm2/*/profile.json; do
    local trig; trig="$(json_get "$t" 'json.dumps([p["Triggers"], p["Triggers Use Interpolated Strings"], p["Enable Triggers in Interactive Apps"]])')"
    assert_eq "$(json_get "$t" 'len(p["Triggers"])')" "8" "$t trigger count"
    assert_eq "$(json_get "$t" '" ".join(x["name"] for x in p["Triggers"])')" "Auto-swatches 1 Auto-swatches 2 Auto-swatches 3 Auto-swatches 4 Auto-swatches 5 Auto-swatches 6 Auto-swatches 7 Auto-swatches 8" "$t trigger names"
    [[ -z "$first" ]] && first="$trig"
    assert_eq "$trig" "$first" "$t triggers"
  done
}

test_build_without_auto_swatches_folder_leaves_triggers_alone() {
  sandbox
  rm -r "$ROOT/auto-swatches"
  json_edit "$ROOT/iterm2/sprite/profile.json" 'p["Triggers"][0]["disabled"] = True; p["Enable Triggers in Interactive Apps"] = False'
  local keys='json.dumps([p[k] for k in ("Triggers", "Triggers Use Interpolated Strings", "Enable Triggers in Interactive Apps")])'
  local before; before="$(json_get "$ROOT/iterm2/sprite/profile.json" "$keys")"
  "$ROOT/sync.sh" push sprite >/dev/null || fail "push failed"
  assert_eq "$(json_get "$ROOT/iterm2/sprite/profile.json" "$keys")" "$before" "trigger keys"
  [[ ! -e "$ROOT/auto-swatches" ]] || fail "build recreated auto-swatches/"
}

test_unknown_theme_fails_with_usage_listing_themes() {
  sandbox
  local out rc
  out="$("$ROOT/sync.sh" push nerd 2>&1)"; rc=$?
  [[ $rc -ne 0 ]] || fail "exit status 0"
  assert_contains "$out" "usage:"
  assert_contains "$out" "themes: $(cd "$ROOT/themes" && ls | tr '\n' ' ' | sed 's/ $//')"
  assert_eq "$(ls "$LIVE_DIR" 2>/dev/null)" "" "nothing written"
}

test_terminal_app_override_selects_iterm2() {
  sandbox
  TERMINAL_APP=iterm2 "$ROOT/sync.sh" push node >/dev/null || fail "push with TERMINAL_APP=iterm2 failed"
  assert_same_file "$LIVE_DIR/node.json" "$ROOT/iterm2/node/profile.json" "live NODE profile"
  local out rc
  out="$(TERMINAL_APP=nope "$ROOT/sync.sh" push sprite 2>&1)"; rc=$?
  [[ $rc -ne 0 ]] || fail "unknown terminal app: exit status 0"
  assert_contains "$out" "unknown terminal app: nope"
  assert_contains "$out" "TERMINAL_APP" "usage names the override"
  assert_eq "$(ls "$LIVE_DIR")" "node.json" "nothing written for an unknown terminal app"
}

test_push_node_writes_only_the_node_live_file() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null || fail "push node failed"
  assert_eq "$(ls "$LIVE_DIR")" "node.json" "live files after push node"
  assert_same_file "$LIVE_DIR/node.json" "$ROOT/iterm2/node/profile.json" "live NODE profile"
}

test_node_palette_is_written_to_light_dark_and_unsuffixed_keys() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null
  local f="$ROOT/iterm2/node/profile.json" key
  for key in "Background Color" "Foreground Color" "Bold Color" "Cursor Color" "Cursor Text Color" "Ansi 1 Color" "Ansi 9 Color" "Selection Color" "Tab Color"; do
    assert_eq "$(json_get "$f" "p['$key (Light)'] == p['$key (Dark)'] == p['$key']")" "True" "$key in three copies"
  done
  assert_contains "$("$ROOT/sync.sh" status node)" "ok       palette.json matches iterm2/node/profile.json" "palette round trip"
}

test_a_node_settings_edit_in_one_mode_comes_back_on_pull() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null
  json_edit "$LIVE_DIR/node.json" 'p["Ansi 2 Color (Light)"]["Red Component"] = 0.0'
  "$ROOT/sync.sh" pull node >/dev/null || fail "pull node failed"
  assert_eq "$(json_get "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 2 Color"][:3]')" "#00" "palette took the edit"
  local f="$ROOT/iterm2/node/profile.json"
  assert_eq "$(json_get "$f" "p['Ansi 2 Color (Light)'] == p['Ansi 2 Color (Dark)'] == p['Ansi 2 Color']")" "True" "copies back in step"
}

# Identity tests check only what the repo owns: Name, Guid and parent profile (by name, "Default"). Fonts, cursor and other
# settings are the person's to change in iTerm2's Settings window (Settings edits), so no test pins them.
test_sprite_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/sprite/profile.json" n="$ROOT/iterm2/node/profile.json" ph="$ROOT/iterm2/phosphor/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "SPRITE Ver.2.21"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(grep -o 'SPRITE_GUID=[0-9A-F-]*' "$ROOT/install.sh" | cut -d= -f2)" "GUID recorded in install.sh"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$n" 'p["Guid"]')" ]] || fail "SPRITE reuses NODE's GUID"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$ph" 'p["Guid"]')" ]] || fail "SPRITE reuses PHOSPHOR's GUID"
  assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent profile, named"
  assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID, which differs per Mac"
  [[ -f "$ROOT/iterm2/sprite/SPRITE-Dark.itermcolors" ]] || fail "SPRITE dark preset missing"
  [[ -f "$ROOT/iterm2/sprite/SPRITE-Light.itermcolors" ]] || fail "SPRITE light preset missing"
}

test_node_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/node/profile.json" s="$ROOT/iterm2/sprite/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "NODE"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(grep -o 'NODE_GUID=[0-9A-F-]*' "$ROOT/install.sh" | cut -d= -f2)" "GUID recorded in install.sh"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$s" 'p["Guid"]')" ]] || fail "NODE reuses SPRITE's GUID"
  assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent profile, named"
  assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID, which differs per Mac"
  [[ -f "$ROOT/iterm2/node/NODE.itermcolors" ]] || fail "NODE preset missing"
}

test_phosphor_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/phosphor/profile.json" s="$ROOT/iterm2/sprite/profile.json" n="$ROOT/iterm2/node/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "PHOSPHOR"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(grep -o 'PHOSPHOR_GUID=[0-9A-F-]*' "$ROOT/install.sh" | cut -d= -f2)" "GUID recorded in install.sh"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$s" 'p["Guid"]')" ]] || fail "PHOSPHOR reuses SPRITE's GUID"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$n" 'p["Guid"]')" ]] || fail "PHOSPHOR reuses NODE's GUID"
  assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent profile, named"
  assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID, which differs per Mac"
  [[ -f "$ROOT/iterm2/phosphor/PHOSPHOR.itermcolors" ]] || fail "PHOSPHOR preset missing"
}

test_suramar_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/suramar/profile.json" s="$ROOT/iterm2/sprite/profile.json" other
  assert_eq "$(json_get "$f" 'p["Name"]')" "SURAMAR"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(grep -o 'SURAMAR_GUID=[0-9A-F-]*' "$ROOT/install.sh" | cut -d= -f2)" "GUID recorded in install.sh"
  for other in sprite node phosphor; do
    [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$ROOT/iterm2/$other/profile.json" 'p["Guid"]')" ]] || fail "SURAMAR reuses $other's GUID"
  done
  assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent profile, named"
  assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID, which differs per Mac"
  [[ -f "$ROOT/iterm2/suramar/SURAMAR.itermcolors" ]] || fail "SURAMAR preset missing"
}

test_push_suramar_writes_only_the_suramar_live_file() {
  sandbox
  "$ROOT/sync.sh" push suramar >/dev/null || fail "push suramar failed"
  assert_eq "$(ls "$LIVE_DIR")" "suramar.json" "live files after push suramar"
  assert_same_file "$LIVE_DIR/suramar.json" "$ROOT/iterm2/suramar/profile.json" "live SURAMAR profile"
  assert_contains "$("$ROOT/sync.sh" status suramar)" "ok       live suramar.json matches" "status"
}

test_install_makes_phosphor_the_default_profile() {
  sandbox
  assert_contains "$(cat "$ROOT/install.sh")" '"Default Bookmark Guid" -string "$PHOSPHOR_GUID"' "PHOSPHOR is the default profile"
  assert_contains "$(cat "$ROOT/install.sh")" 'link "$ROOT/themes/phosphor/starship.toml" "$HOME/.config/starship.toml"' "fallback prompt link"
}

test_push_phosphor_writes_only_the_phosphor_live_file() {
  sandbox
  "$ROOT/sync.sh" push phosphor >/dev/null || fail "push phosphor failed"
  assert_eq "$(ls "$LIVE_DIR")" "phosphor.json" "live files after push phosphor"
  assert_same_file "$LIVE_DIR/phosphor.json" "$ROOT/iterm2/phosphor/profile.json" "live PHOSPHOR profile"
}

test_terminal_app_defaults_to_iterm2_on_macos() {
  [[ "$(uname -s)" == Darwin ]] || skip "iTerm2 is the platform default only on macOS"
  sandbox
  env -u TERMINAL_APP "$ROOT/sync.sh" push node >/dev/null || fail "push without TERMINAL_APP failed"
  assert_same_file "$LIVE_DIR/node.json" "$ROOT/iterm2/node/profile.json" "live NODE profile"
}

test_terminal_app_defaults_to_windows_terminal_on_windows() {
  on_windows || skip "Windows Terminal is the platform default only on Windows"
  sandbox
  env -u TERMINAL_APP "$ROOT/sync.sh" push node >/dev/null || fail "push without TERMINAL_APP failed"
  [[ -f "$WT_SETTINGS" ]] || fail "push wrote no Windows Terminal settings.json"
  [[ ! -e "$LIVE_DIR" ]] || fail "push wrote iTerm2 live profiles"
  assert_contains "$(env -u TERMINAL_APP "$ROOT/sync.sh" status node)" "ok       live node profile and schemes in settings.json match" "status"
}

# python.org's Windows installer provides python and py, and the python3 that Windows finds may be
# the Microsoft Store stub, which exits 9009 without running anything. Both terminal apps' sync
# get python3 from tools/python.sh.
test_sync_finds_python_when_python3_is_the_store_stub() {
  sandbox
  local bin="$TMP_BASE/bin.$RANDOM" real stub
  real="$(python3 -c 'import sys; print(sys.executable)')"   # the interpreter, not a shell function
  if on_windows; then real="$(cygpath -u "$real")"; fi
  mkdir -p "$bin"
  for stub in python3 py; do   # only python works, so the test cannot pass through py -3
    printf '#!/usr/bin/env bash\necho "Python was not found" >&2\nexit 9009\n' >"$bin/$stub"
  done
  printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "$real" >"$bin/python"
  chmod +x "$bin/python3" "$bin/py" "$bin/python"
  local out; out="$(PATH="$bin:$PATH" "$ROOT/sync.sh" push node 2>&1)" || fail "push failed: $out"
  assert_same_file "$LIVE_DIR/node.json" "$ROOT/iterm2/node/profile.json" "live NODE profile"
  assert_contains "$(PATH="$bin:$PATH" "$ROOT/sync.sh" status node)" "ok       live node.json matches" "status"
  out="$(PATH="$bin:$PATH" TERMINAL_APP=windows-terminal "$ROOT/sync.sh" push node 2>&1)" || fail "Windows Terminal push failed: $out"
  assert_contains "$(PATH="$bin:$PATH" TERMINAL_APP=windows-terminal "$ROOT/sync.sh" status node)" \
    "ok       live node profile and schemes in settings.json match" "Windows Terminal status"
}

# Python on Windows writes CRLF unless told otherwise; the repo's files keep LF.
test_push_and_pull_write_lf() {
  sandbox
  "$ROOT/sync.sh" push sprite >/dev/null || fail "push failed"
  json_edit "$LIVE_DIR/sprite.json" 'p["Blur Radius"] = 9'
  "$ROOT/sync.sh" pull sprite >/dev/null || fail "pull failed"
  TERMINAL_APP=windows-terminal "$ROOT/sync.sh" push sprite >/dev/null || fail "Windows Terminal push failed"
  local f
  for f in "$ROOT/iterm2/sprite/"* "$ROOT/themes/sprite/palette.json" "$ROOT/auto-swatches/triggers.json" "$LIVE_DIR/sprite.json" \
    "$ROOT/windows-terminal/sprite/profile.json" "$WT_SETTINGS"; do
    if grep -q $'\r' "$f"; then fail "CRLF in $f"; fi
  done
}

run_tests
