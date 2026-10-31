#!/usr/bin/env bash
# Seam 1: sync.sh (and the build tool behind it) against a temporary HOME on a copy of the repo.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# The SPRITE profile and presets as last changed on purpose (the Settings pull that added Esc+).
# Move this pin only when SPRITE is changed on purpose.
SPRITE_PIN=5103ccc

test_sprite_build_matches_pinned_profile_byte_for_byte() {
  sandbox
  git -C "$REAL_ROOT" cat-file -e "$SPRITE_PIN" 2>/dev/null || { fail "commit $SPRITE_PIN not in $REAL_ROOT"; return; }
  "$ROOT/sync.sh" push >/dev/null || fail "push failed"
  local f
  for f in profile.json SPRITE-Dark.itermcolors SPRITE-Light.itermcolors; do
    git -C "$REAL_ROOT" show "$SPRITE_PIN:themes/sprite/$f" >"$TMP_BASE/$f"
  done
  assert_same_file "$ROOT/themes/sprite/profile.json" "$TMP_BASE/profile.json" "repo profile"
  assert_same_file "$LIVE_DIR/sprite.json" "$TMP_BASE/profile.json" "live profile keeps its bytes"
  assert_same_file "$ROOT/themes/sprite/SPRITE-Dark.itermcolors" "$TMP_BASE/SPRITE-Dark.itermcolors" "dark preset"
  assert_same_file "$ROOT/themes/sprite/SPRITE-Light.itermcolors" "$TMP_BASE/SPRITE-Light.itermcolors" "light preset"
}

test_build_leaves_committed_files_unchanged() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null || fail "push failed"
  for t in "$ROOT"/themes/*/; do "$ROOT/sync.sh" push "$(basename "$t")" >/dev/null || fail "push $t"; done
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "build changed committed files"
}

test_build_tool_without_theme_acts_on_sprite() {
  sandbox
  python3 -I "$ROOT/tools/build-iterm.py" build >/dev/null || fail "build without theme failed"
  python3 -I "$ROOT/tools/build-iterm.py" extract >/dev/null || fail "extract without theme failed"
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
  mkdir -p "$HOME/.config" && ln -s "$ROOT/starship/starship.toml" "$HOME/.config/starship.toml"
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "BROKEN   $HOME/.config/starship.toml (expected symlink to $ROOT/themes/sprite/starship.toml" "stale starship link"
  assert_contains "$out" "BROKEN   $HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py (expected symlink to $ROOT/auto-swatches/hex_sgr.py" "auto-swatches link"
}

test_status_reports_missing_git_hooks() {
  sandbox
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "MISSING  core.hooksPath is not githooks (run ./install.sh)" "hooks line"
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
  assert_eq "$(json_get "$ROOT/themes/sprite/profile.json" 'p["Blur Radius"]')" "9" "repo profile"
  assert_eq "$(json_get "$ROOT/themes/sprite/palette.json" 'd["light"]["Background Color"]')" "#00CFC2" "palette"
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
  for t in "$ROOT"/themes/*/profile.json; do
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
  json_edit "$ROOT/themes/sprite/profile.json" 'p["Triggers"][0]["disabled"] = True; p["Enable Triggers in Interactive Apps"] = False'
  local keys='json.dumps([p[k] for k in ("Triggers", "Triggers Use Interpolated Strings", "Enable Triggers in Interactive Apps")])'
  local before; before="$(json_get "$ROOT/themes/sprite/profile.json" "$keys")"
  "$ROOT/sync.sh" push sprite >/dev/null || fail "push failed"
  assert_eq "$(json_get "$ROOT/themes/sprite/profile.json" "$keys")" "$before" "trigger keys"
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

test_push_node_writes_only_the_node_live_file() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null || fail "push node failed"
  assert_eq "$(ls "$LIVE_DIR")" "node.json" "live files after push node"
  assert_same_file "$LIVE_DIR/node.json" "$ROOT/themes/node/profile.json" "live NODE profile"
}

test_node_palette_is_written_to_light_dark_and_unsuffixed_keys() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null
  local f="$ROOT/themes/node/profile.json" key
  for key in "Background Color" "Foreground Color" "Bold Color" "Cursor Color" "Cursor Text Color" "Ansi 1 Color" "Ansi 9 Color" "Selection Color" "Tab Color"; do
    assert_eq "$(json_get "$f" "p['$key (Light)'] == p['$key (Dark)'] == p['$key']")" "True" "$key in three copies"
  done
  assert_contains "$("$ROOT/sync.sh" status node)" "ok       palette.json matches themes/node/profile.json" "palette round trip"
}

test_a_node_settings_edit_in_one_mode_comes_back_on_pull() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null
  json_edit "$LIVE_DIR/node.json" 'p["Ansi 2 Color (Light)"]["Red Component"] = 0.0'
  "$ROOT/sync.sh" pull node >/dev/null || fail "pull node failed"
  assert_eq "$(json_get "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 2 Color"][:3]')" "#00" "palette took the edit"
  local f="$ROOT/themes/node/profile.json"
  assert_eq "$(json_get "$f" "p['Ansi 2 Color (Light)'] == p['Ansi 2 Color (Dark)'] == p['Ansi 2 Color']")" "True" "copies back in step"
}

test_node_profile_identity_font_and_cursor() {
  sandbox
  local f="$ROOT/themes/node/profile.json" s="$ROOT/themes/sprite/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "NODE"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(grep -o 'NODE_GUID=[0-9A-F-]*' "$ROOT/install.sh" | cut -d= -f2)" "GUID recorded in install.sh"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$s" 'p["Guid"]')" ]] || fail "NODE reuses SPRITE's GUID"
  assert_eq "$(json_get "$f" 'p["Dynamic Profile Parent GUID"]')" "$(json_get "$s" 'p["Dynamic Profile Parent GUID"]')" "parent profile"
  assert_eq "$(json_get "$f" 'p["Normal Font"].split()[0]')" "ShareTechMono-Regular" "font"
  assert_eq "$(json_get "$f" 'p["Non Ascii Font"]')" "$(json_get "$s" 'p["Non Ascii Font"]')" "non-ASCII font"
  assert_eq "$(json_get "$f" 'p["Cursor Type"]')" "2" "block cursor"
  assert_eq "$(json_get "$f" 'p["Use Tab Color"]')" "True" "tab color"
  [[ -f "$ROOT/themes/node/NODE.itermcolors" ]] || fail "NODE preset missing"
  assert_contains "$(cat "$ROOT/install.sh")" '"Default Bookmark Guid" -string "$SPRITE_GUID"' "SPRITE stays default"
}

test_phosphor_profile_identity_font_and_blinking_cursor() {
  sandbox
  local f="$ROOT/themes/phosphor/profile.json" s="$ROOT/themes/sprite/profile.json" n="$ROOT/themes/node/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "PHOSPHOR"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(grep -o 'PHOSPHOR_GUID=[0-9A-F-]*' "$ROOT/install.sh" | cut -d= -f2)" "GUID recorded in install.sh"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$s" 'p["Guid"]')" ]] || fail "PHOSPHOR reuses SPRITE's GUID"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$n" 'p["Guid"]')" ]] || fail "PHOSPHOR reuses NODE's GUID"
  assert_eq "$(json_get "$f" 'p["Dynamic Profile Parent GUID"]')" "$(json_get "$s" 'p["Dynamic Profile Parent GUID"]')" "parent profile"
  assert_eq "$(json_get "$f" 'p["Normal Font"].split()[0]')" "ShareTechMono-Regular" "font"
  assert_eq "$(json_get "$f" 'p["Cursor Type"]')" "2" "block cursor"
  assert_eq "$(json_get "$f" 'p["Blinking Cursor"]')" "True" "blinking cursor"
  assert_eq "$(json_get "$f" 'p.get("Background Image Location", "")')" "" "no scanline image"
  [[ -f "$ROOT/themes/phosphor/PHOSPHOR.itermcolors" ]] || fail "PHOSPHOR preset missing"
}

test_push_phosphor_writes_only_the_phosphor_live_file() {
  sandbox
  "$ROOT/sync.sh" push phosphor >/dev/null || fail "push phosphor failed"
  assert_eq "$(ls "$LIVE_DIR")" "phosphor.json" "live files after push phosphor"
  assert_same_file "$LIVE_DIR/phosphor.json" "$ROOT/themes/phosphor/profile.json" "live PHOSPHOR profile"
}

run_tests
