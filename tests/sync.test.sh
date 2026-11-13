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

test_push_writes_the_sprite_name_and_guid_to_the_live_profile() {
  sandbox
  "$ROOT/sync.sh" push sprite >/dev/null || fail "push sprite failed"
  assert_eq "$(json_get "$LIVE_DIR/sprite.json" 'p["Name"]')" "SPRITE" "live profile name"
  assert_eq "$(json_get "$LIVE_DIR/sprite.json" 'p["Guid"]')" "$(recorded_guid SPRITE)" "live profile GUID"
}

test_status_without_theme_reports_every_theme_and_all_ok_after_push() {
  sandbox; link_home
  local t out
  for t in "$ROOT"/themes/*/; do "$ROOT/sync.sh" push "$(basename "$t")" >/dev/null || fail "push $t"; done
  "$ROOT/sync.sh" reference >/dev/null || fail "reference failed"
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
  mkdir -p "$HOME/.config" && ln -s "$ROOT/themes/phosphor/starship.toml" "$HOME/.config/starship.toml"
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "BROKEN   $HOME/.config/starship.toml (expected symlink to $ROOT/themes/node/starship.toml" "stale starship link"
  assert_contains "$out" "BROKEN   $HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py (expected symlink to $ROOT/auto-swatches/hex_sgr.py" "auto-swatches link"
  assert_contains "$out" "BROKEN   $HOME/.claude/themes/terminal.json (expected symlink to $ROOT/claude-code/terminal.json" "Claude Code theme link"
  assert_contains "$out" "BROKEN   $HOME/.bashrc (expected symlink to $ROOT/bash/bashrc; see Symlinks in docs/manual-setup.md)" "broken link names the guide"
  assert_not_contains "$out" "install" "status names no installer"
}

test_status_shows_the_claude_code_theme_link_ok() {
  sandbox; link_home
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" "ok       $HOME/.claude/themes/terminal.json -> $ROOT/claude-code/terminal.json" "Claude Code theme link"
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
  assert_contains "$out" "MISSING  core.hooksPath is not githooks (run git config core.hooksPath githooks; see Git hooks in docs/manual-setup.md)" "hooks line"
}

# Git worktree tools set core.hooksPath to the absolute path; both forms name the same folder.
test_status_accepts_git_hooks_set_as_a_relative_or_an_absolute_path() {
  sandbox
  local value
  for value in githooks "$ROOT/githooks" "$ROOT/bash/../githooks/"; do
    git -C "$ROOT" config core.hooksPath "$value"
    assert_contains "$("$ROOT/sync.sh" status)" "ok       core.hooksPath -> $value" "core.hooksPath=$value"
  done
}

test_status_reports_git_hooks_set_to_another_folder_as_missing() {
  sandbox
  local value
  mkdir -p "$ROOT/other"
  for value in other "$ROOT/other" "$HOME/githooks"; do
    git -C "$ROOT" config core.hooksPath "$value"
    assert_contains "$("$ROOT/sync.sh" status)" "MISSING  core.hooksPath is not githooks (run git config core.hooksPath githooks; see Git hooks in docs/manual-setup.md)" "core.hooksPath=$value"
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

test_sync_without_uv_names_homebrew_and_the_guide_and_changes_nothing() {
  sandbox; link_home
  local no_uv cmd out rc; no_uv="$(path_without uv uvx)"
  for cmd in status "push node" "pull sprite"; do
    # shellcheck disable=SC2086
    out="$(PATH="$no_uv" "$ROOT/sync.sh" $cmd 2>&1)"; rc=$?
    assert_status "$rc" 2 "sync.sh $cmd without uv"
    assert_contains "$out" "brew install uv" "sync.sh $cmd without uv: the command that installs it"
    assert_contains "$out" "docs/manual-setup.md" "sync.sh $cmd without uv: the guide"
    assert_not_contains "$out" "./install" "sync.sh $cmd without uv: no installer"
  done
  for cmd in tools/contrast.py iterm2/build.py; do
    out="$(PATH="$no_uv" python3 -I "$ROOT/$cmd" node 2>&1)"; rc=$?
    assert_status "$rc" 2 "$cmd without uv"
    assert_contains "$out" "brew install uv" "$cmd without uv: the command that installs it"
    assert_contains "$out" "docs/manual-setup.md" "$cmd without uv: the guide"
    assert_not_contains "$out" "./install" "$cmd without uv: no installer"
  done
  assert_eq "$(ls "$LIVE_DIR" 2>/dev/null)" "" "live files written"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo changed"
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

# recorded_guid NAME: the profile GUID a theme has had since it was added. iTerm2 knows a profile by its
# GUID (windows, arrangements and the default-profile setting name it), so it never changes.
recorded_guid() {
  case "$1" in
    SPRITE) echo 5B21D0C0-0221-4A11-9E00-07AC0D000221 ;;
    NODE) echo 986EFFD6-46A2-4E2A-A4B8-7548F4127980 ;;
    PHOSPHOR) echo 66417556-39F6-45DE-AB0B-B4DB2A94DB55 ;;
    SURAMAR) echo CF03E61F-AD82-49EF-B2C5-F8581BEBD05F ;;
    SAKURA) echo 6820512A-B2F6-4EA2-B63D-ED0A978027BD ;;
  esac
}

# shared_setting PROFILE EXPR: EXPR over the theme profile `p`, where a key the profile leaves out
# reads from the reference parent profile.
shared_setting() {
  python3 -I -c '
import collections, json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
parent = json.load(open(sys.argv[2], encoding="utf-8"))["profile"]
p = collections.ChainMap(d["Profiles"][0], parent)
print(eval(sys.argv[3]))' "$1" "$ROOT/iterm2/reference/parent-profile.json" "$2"
}

# The five themes share one font size, no transparency or blur, the left Option key as Esc+, and one
# status bar (a git component and a fixed spacer, auto-rainbow style 3): the owner's decision in #51.
# A theme profile leaves out a setting equal to the parent profile's value (iTerm2 drops such keys on
# a Settings edit, and the owner keeps profiles minimal), so a missing key reads as the value in the
# reference parent profile, iterm2/reference/parent-profile.json. A key missing from both fails.
test_every_theme_has_the_shared_font_window_key_and_status_bar_settings() {
  sandbox
  local t f first=""
  for t in sprite node phosphor suramar sakura; do
    f="$ROOT/iterm2/$t/profile.json"
    assert_eq "$(shared_setting "$f" 'p["Normal Font"]')" "ShareTechMono-Regular 14" "$t normal font"
    assert_eq "$(shared_setting "$f" 'p["Non Ascii Font"]')" "JetBrainsMonoNFM-Regular 10" "$t non-ASCII font"
    assert_eq "$(shared_setting "$f" 'p["Transparency"] == 0')" "True" "$t transparency"
    assert_eq "$(shared_setting "$f" 'p["Blur"]')" "False" "$t blur"
    assert_eq "$(shared_setting "$f" 'p["Option Key Sends"]')" "2" "$t left Option key sends Esc+"
    assert_eq "$(shared_setting "$f" 'p["Show Status Bar"]')" "True" "$t shows the status bar"
    assert_eq "$(shared_setting "$f" '[c["class"] for c in p["Status Bar Layout"]["components"]]')" "['iTermStatusBarGitComponent', 'iTermStatusBarFixedSpacerComponent']" "$t status bar components"
    assert_eq "$(shared_setting "$f" 'p["Status Bar Layout"]["advanced configuration"]["auto-rainbow style"]')" "3" "$t auto-rainbow style"
    local bar; bar="$(shared_setting "$f" 'json.dumps(p["Status Bar Layout"], sort_keys=True)')"
    [[ -z "$first" ]] && first="$bar"
    assert_eq "$bar" "$first" "$t status bar equals SPRITE's"
  done
}

# Identity tests check what the repo owns: Name, Guid and parent profile (by name, "Default"). Other
# settings are the person's to change in iTerm2's Settings window (Settings edits); only the shared
# settings above are pinned.
test_sprite_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/sprite/profile.json" n="$ROOT/iterm2/node/profile.json" ph="$ROOT/iterm2/phosphor/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "SPRITE"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(recorded_guid SPRITE)" "GUID kept since the theme was added"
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
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(recorded_guid NODE)" "GUID kept since the theme was added"
  [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$s" 'p["Guid"]')" ]] || fail "NODE reuses SPRITE's GUID"
  assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent profile, named"
  assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID, which differs per Mac"
  [[ -f "$ROOT/iterm2/node/NODE.itermcolors" ]] || fail "NODE preset missing"
}

test_phosphor_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/phosphor/profile.json" s="$ROOT/iterm2/sprite/profile.json" n="$ROOT/iterm2/node/profile.json"
  assert_eq "$(json_get "$f" 'p["Name"]')" "PHOSPHOR"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(recorded_guid PHOSPHOR)" "GUID kept since the theme was added"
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
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(recorded_guid SURAMAR)" "GUID kept since the theme was added"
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

test_sakura_profile_identity() {
  sandbox
  local f="$ROOT/iterm2/sakura/profile.json" other
  assert_eq "$(json_get "$f" 'p["Name"]')" "SAKURA"
  assert_eq "$(json_get "$f" 'p["Guid"]')" "$(recorded_guid SAKURA)" "GUID kept since the theme was added"
  for other in sprite node phosphor suramar; do
    [[ "$(json_get "$f" 'p["Guid"]')" != "$(json_get "$ROOT/iterm2/$other/profile.json" 'p["Guid"]')" ]] || fail "SAKURA reuses $other's GUID"
  done
  assert_eq "$(json_get "$f" 'p.get("Dynamic Profile Parent Name")')" "Default" "parent profile, named"
  assert_eq "$(json_get "$f" '"Dynamic Profile Parent GUID" in p')" "False" "no parent GUID, which differs per Mac"
  assert_eq "$(json_get "$f" 'p["Blinking Cursor"]')" "True" "blinking cursor"
  [[ -f "$ROOT/iterm2/sakura/SAKURA.itermcolors" ]] || fail "SAKURA preset missing"
}

# SAKURA has a single palette: the build writes it to the (Light), (Dark) and unsuffixed keys and
# into the preset, so the window looks the same in both macOS modes.
test_sakura_palette_is_written_to_all_three_key_sets_and_the_preset() {
  sandbox
  local f="$ROOT/iterm2/sakura/profile.json" preset="$ROOT/iterm2/sakura/SAKURA.itermcolors" key
  for key in "Background Color" "Foreground Color" "Ansi 1 Color" "Cursor Color"; do
    assert_eq "$(json_get "$f" "p['$key (Light)'] == p['$key (Dark)'] == p['$key']")" "True" "$key in step"
  done
  assert_eq "$(json_get "$f" "'%02X%02X%02X' % tuple(round(p['Background Color (Dark)'][c + ' Component'] * 255) for c in ('Red', 'Green', 'Blue'))")" "1A1418" "background"
  assert_eq "$(json_get "$f" "'%02X%02X%02X' % tuple(round(p['Foreground Color (Light)'][c + ' Component'] * 255) for c in ('Red', 'Green', 'Blue'))")" "FFB7C5" "foreground"
  assert_eq "$(python3 -c '
import plistlib, sys
d = plistlib.load(open(sys.argv[1], "rb"))["Foreground Color"]
print("%02X%02X%02X" % tuple(round(d[c + " Component"] * 255) for c in ("Red", "Green", "Blue")))' "$preset")" "FFB7C5" "preset foreground"
  assert_eq "$(json_get "$f" 'len(p["Triggers"])')" "$(json_get "$ROOT/auto-swatches/triggers.json" 'len(d["Triggers"])')" "auto-swatches"
}

test_push_sakura_writes_only_the_sakura_live_file() {
  sandbox
  "$ROOT/sync.sh" push sakura >/dev/null || fail "push sakura failed"
  assert_eq "$(ls "$LIVE_DIR")" "sakura.json" "live files after push sakura"
  assert_same_file "$LIVE_DIR/sakura.json" "$ROOT/iterm2/sakura/profile.json" "live SAKURA profile"
  assert_contains "$("$ROOT/sync.sh" status sakura)" "ok       live sakura.json matches" "status"
}

# A fresh Mac has no DynamicProfiles folder: the first push of each theme makes it and the live profile.
test_first_push_on_a_fresh_mac_creates_each_live_profile() {
  sandbox
  [[ ! -e "$HOME/Library" ]] || fail "the sandbox HOME is not empty"
  local t
  for t in sprite node phosphor suramar sakura; do
    "$ROOT/sync.sh" push "$t" >/dev/null || fail "first push of $t failed"
    assert_same_file "$LIVE_DIR/$t.json" "$ROOT/iterm2/$t/profile.json" "$t live profile"
    assert_contains "$("$ROOT/sync.sh" status "$t")" "ok       live $t.json matches iterm2/$t/profile.json" "$t status"
  done
}

test_push_phosphor_writes_only_the_phosphor_live_file() {
  sandbox
  "$ROOT/sync.sh" push phosphor >/dev/null || fail "push phosphor failed"
  assert_eq "$(ls "$LIVE_DIR")" "phosphor.json" "live files after push phosphor"
  assert_same_file "$LIVE_DIR/phosphor.json" "$ROOT/iterm2/phosphor/profile.json" "live PHOSPHOR profile"
}

# The repo's files keep LF, as .gitattributes sets them.
test_push_and_pull_write_lf() {
  sandbox
  "$ROOT/sync.sh" push sprite >/dev/null || fail "push failed"
  json_edit "$LIVE_DIR/sprite.json" 'p["Blur Radius"] = 9'
  "$ROOT/sync.sh" pull sprite >/dev/null || fail "pull failed"
  local f
  for f in "$ROOT/iterm2/sprite/"* "$ROOT/themes/sprite/palette.json" "$ROOT/auto-swatches/triggers.json" "$LIVE_DIR/sprite.json"; do
    if grep -q $'\r' "$f"; then fail "CRLF in $f"; fi
  done
}

# No test reaches a program that changes the Mac: in a sandbox, in an interactive shell started in
# it and with a program taken off PATH, each one is a stand-in from the test's own folder.
test_no_test_reaches_a_program_that_changes_the_mac() {
  sandbox; link_home
  local program where
  for program in "${GUARDED_PROGRAMS[@]}"; do
    where="$(command -v "$program")"
    [[ "$where" == "$TMP_BASE"/* ]] || fail "$program resolves to $where"
    where="$(PATH="$(path_without uv uvx)" bash -c "command -v $program")"
    [[ "$where" == "$TMP_BASE"/* ]] || fail "$program without uv resolves to $where"
    where="$(env -u ITERM_PROFILE TERM=xterm-256color bash -ic "command -v $program" 2>/dev/null | tail -1)"
    [[ "$where" == "$TMP_BASE"/* ]] || fail "$program in an interactive shell resolves to $where"
  done
  sudo true 2>/dev/null && fail "the sudo stand-in ran a command"
  assert_contains "$(cat "$STAND_IN_CALLS")" "sudo true" "the stand-in logs its call"
}

run_tests
