#!/usr/bin/env bash
# The reference settings: ./sync.sh reference copies the parent profile and the chosen iTerm2 app
# settings from iTerm2's preferences into iterm2/reference/, and ./sync.sh status compares them.
# The preferences come from the defaults stand-in (tests/lib.sh), which serves
# tests/fixtures/iterm2-preferences.plist; no test reads the real ones.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

PARENT_REL="iterm2/reference/parent-profile.json"
APP_REL="iterm2/reference/app-settings.json"

# parent_edit STATEMENT: run a Python statement over the stand-in's parent profile `p` and save.
parent_edit() { prefs_edit 'p = next(p for p in d["New Bookmarks"] if p["Name"] == "Default" and not p.get("Is Dynamic Profile")); '"$1"; }

# reference_block: the "reference settings:" block of ./sync.sh status.
reference_block() { "$ROOT/sync.sh" status | sed -n '/^reference settings:$/,/^[A-Z]*:$/p' | grep '^  '; }

test_reference_copies_the_parent_profile_and_the_chosen_app_settings() {
  sandbox
  local out; out="$("$ROOT/sync.sh" reference 2>&1)" || fail "reference failed: $out"
  local parent="$ROOT/$PARENT_REL" app="$ROOT/$APP_REL"
  # The ordinary profile named "Default", not the dynamic profile of the same name listed before it.
  assert_eq "$(json_get "$parent" 'd["profile"]["Normal Font"]')" "JetBrainsMonoNFM-Regular 14" "parent profile font"
  assert_eq "$(json_get "$parent" 'd["profile"]["Name"]')" "Default" "parent profile name"
  assert_eq "$(json_get "$parent" '[t["action"] for t in d["profile"]["Triggers"]]')" "['iTermEnterWorkgroupTrigger', 'iTermExitWorkgroupTrigger']" "triggers copied"
  assert_eq "$(json_get "$parent" 'round(d["profile"]["Background Color (Dark)"]["Blue Component"], 4)')" "0.1804" "colors copied"
  assert_eq "$(json_get "$parent" 'd["profile"]["Jobs to Ignore"]')" "['rlogin', 'ssh', 'slogin', 'telnet']" "lists copied"
  assert_eq "$(json_get "$app" 'sorted(d["settings"])')" "['DimInactiveSplitPanes', 'EnableProxyIcon', 'SeparateStatusBarsPerPane', 'ShowPaneTitlesEvenIfOnlyOnePane', 'SplitPaneDimmingAmount', 'TabStyleWithAutomaticOption', 'TerminalMargin', 'TerminalVMargin', 'ToolbeltTools']" "the chosen app settings"
  assert_eq "$(json_get "$app" '[d["settings"][k] for k in ("TerminalMargin", "TerminalVMargin", "EnableProxyIcon", "DimInactiveSplitPanes", "SplitPaneDimmingAmount", "ToolbeltTools")]')" "[30, 10, True, False, 0.14245535714285715, ['Session Status']]" "app setting values"
  assert_eq "$(find "$HOME" -mindepth 1)" "" "files written into HOME"
}

# The window theme (Appearance > General > Theme) is a chosen app setting: 5 is Minimal, 4 Automatic.
test_reference_copies_the_window_theme() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  assert_eq "$(json_get "$ROOT/$APP_REL" 'd["settings"].get("TabStyleWithAutomaticOption")')" "5" "the window theme copied"
}

test_status_reports_a_changed_window_theme() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  prefs_edit 'd["TabStyleWithAutomaticOption"] = 4'
  assert_eq "$(reference_block)" "  ok       $PARENT_REL matches the parent profile \"Default\""$'\n'"  DIFFERS  $APP_REL differs from iTerm2's app settings -> ./sync.sh reference" "the window theme changed"
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "refresh failed"
  assert_eq "$(json_get "$ROOT/$APP_REL" 'd["settings"]["TabStyleWithAutomaticOption"]')" "4" "the refresh took the change"
  assert_not_contains "$(reference_block)" "DIFFERS" "status after the refresh"
}

# A Mac that never changed the window theme holds no key: iTerm2 then uses Automatic (4).
test_an_unset_window_theme_counts_as_automatic() {
  sandbox
  prefs_edit 'del d["TabStyleWithAutomaticOption"]'
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  assert_eq "$(json_get "$ROOT/$APP_REL" 'd["settings"]["TabStyleWithAutomaticOption"]')" "4" "an unset window theme is copied as Automatic"
  assert_not_contains "$(reference_block)" "DIFFERS" "status with the key unset"
  prefs_edit 'd["TabStyleWithAutomaticOption"] = 4'
  assert_not_contains "$(reference_block)" "DIFFERS" "the window theme written at its default"
}

test_reference_leaves_out_what_belongs_to_one_mac() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  local parent="$ROOT/$PARENT_REL" app="$ROOT/$APP_REL" key
  for key in Guid "Working Directory" "Log Directory" "Example Data"; do
    assert_eq "$(json_get "$parent" "'$key' in d['profile']")" "False" "parent profile keeps $key"
  done
  assert_eq "$(json_get "$parent" '"Background Image Location" in d["profile"]')" "False" "parent profile keeps a path key"
  local text; text="$(cat "$parent" "$app")"
  assert_not_contains "$text" "/Users/" "a path in the home folder"
  assert_not_contains "$text" "00000000-0000-4000-8000" "a GUID of this Mac"
  assert_not_contains "$text" "986EFFD6-46A2-4E2A-A4B8-7548F4127980" "the default profile's GUID"
  assert_not_contains "$text" "example.invalid" "a URL of this Mac"
  assert_not_contains "$text" "NoSync" "a NoSync key"
  assert_not_contains "$text" "Workgroups" "a data blob"
  assert_not_contains "$text" "HideTab" "an app setting outside the chosen set"
}

test_reference_run_twice_with_no_change_writes_identical_files() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "first reference failed"
  cp "$ROOT/$PARENT_REL" "$HOME/../parent.1"; cp "$ROOT/$APP_REL" "$HOME/../app.1"
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "second reference failed"
  assert_same_file "$ROOT/$PARENT_REL" "$HOME/../parent.1" "parent profile after a second run"
  assert_same_file "$ROOT/$APP_REL" "$HOME/../app.1" "app settings after a second run"
  local f
  for f in "$ROOT/$PARENT_REL" "$ROOT/$APP_REL"; do
    if grep -q $'\r' "$f"; then fail "CRLF in $f"; fi
    [[ "$(tail -c1 "$f" | od -An -c | tr -d ' ')" == '\n' ]] || fail "no final newline in $f"
  done
  # Committed, a refresh with no change leaves git clean.
  git -C "$ROOT" add -A && git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid commit -qm refresh
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "third reference failed"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "a refresh with no change"
}

test_status_reports_the_reference_settings_ok_after_a_refresh() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  local out; out="$("$ROOT/sync.sh" status)"
  assert_contains "$out" $'git hooks:' "status still reports the git hooks"
  assert_eq "$(reference_block)" "  ok       $PARENT_REL matches the parent profile \"Default\""$'\n'"  ok       $APP_REL matches iTerm2's app settings" "reference settings block"
}

test_status_reports_a_changed_setting_with_the_refresh_command() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  prefs_edit 'd["TerminalMargin"] = 12'
  assert_eq "$(reference_block)" "  ok       $PARENT_REL matches the parent profile \"Default\""$'\n'"  DIFFERS  $APP_REL differs from iTerm2's app settings -> ./sync.sh reference" "an app setting changed"
  parent_edit 'p["Normal Font"] = "JetBrainsMonoNFM-Regular 10"'
  assert_contains "$(reference_block)" "  DIFFERS  $PARENT_REL differs from the parent profile \"Default\" -> ./sync.sh reference" "the parent profile changed"
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "refresh failed"
  assert_eq "$(json_get "$ROOT/$APP_REL" 'd["settings"]["TerminalMargin"]')" "12" "the refresh took the change"
  assert_not_contains "$(reference_block)" "DIFFERS" "status after the refresh"
}

# iTerm2 writes many app settings at their default value: an absent app setting counts as its
# default, and status compares the chosen app settings by value.
test_status_compares_the_app_settings_by_value() {
  sandbox
  prefs_edit 'del d["EnableProxyIcon"]; del d["DimInactiveSplitPanes"]'
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  assert_eq "$(json_get "$ROOT/$APP_REL" '[d["settings"]["EnableProxyIcon"], d["settings"]["DimInactiveSplitPanes"]]')" "[False, True]" "an unset app setting is copied at iTerm2's built-in default"
  prefs_edit 'd["EnableProxyIcon"] = False; d["DimInactiveSplitPanes"] = True'
  parent_edit 'p["Transparency"] = 0; p["Horizontal Spacing"] = 1'
  assert_not_contains "$(reference_block)" "DIFFERS" "app settings written at their default value, numbers written as integers"
  # The toolbelt setting has no known default: present or absent is the comparison.
  prefs_edit 'del d["ToolbeltTools"]'
  assert_contains "$(reference_block)" "  DIFFERS  $APP_REL differs from iTerm2's app settings -> ./sync.sh reference" "the toolbelt setting goes"
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "refresh failed"
  assert_eq "$(json_get "$ROOT/$APP_REL" '"ToolbeltTools" in d["settings"]')" "False" "an unset toolbelt setting is left out"
  assert_not_contains "$(reference_block)" "DIFFERS" "status after the refresh"
}

# The parent profile's copy is compared as it is: a key written at its default is a difference too,
# and the refresh clears it.
test_status_compares_the_parent_profile_key_by_key() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  local differs="  DIFFERS  $PARENT_REL differs from the parent profile \"Default\" -> ./sync.sh reference"
  parent_edit 'p["Visual Bell"] = False'
  assert_contains "$(reference_block)" "$differs" "a parent-profile key written at its default value"
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "refresh failed"
  assert_eq "$(json_get "$ROOT/$PARENT_REL" 'd["profile"]["Visual Bell"]')" "False" "the refresh took the new key"
  assert_not_contains "$(reference_block)" "DIFFERS" "status after the refresh"
  parent_edit 'del p["Custom Directory"]'
  assert_contains "$(reference_block)" "$differs" "a held parent-profile key goes"
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "refresh failed"
  assert_not_contains "$(reference_block)" "DIFFERS" "status after the second refresh"
}

test_status_says_plainly_when_the_preferences_cannot_be_read() {
  sandbox; link_home
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  rm "$ITERM2_PREFS"
  local out rc; out="$("$ROOT/sync.sh" status 2>&1)"; rc=$?
  assert_status "$rc" 0 "status without readable preferences"
  assert_contains "$out" "reference settings:"$'\n'"  UNKNOWN  iTerm2's preferences could not be read (defaults export com.googlecode.iterm2 -); the reference settings are not compared" "plain line"
  assert_not_contains "$out" "Traceback" "error trace"
  assert_contains "$out" "SPRITE:" "status goes on to the themes"
}

test_status_says_plainly_when_there_is_no_default_profile() {
  sandbox
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  prefs_edit 'd["New Bookmarks"] = [p for p in d["New Bookmarks"] if p.get("Is Dynamic Profile")]'
  assert_eq "$(reference_block)" "  UNKNOWN  iTerm2's preferences hold no profile named \"Default\"; $PARENT_REL is not compared"$'\n'"  ok       $APP_REL matches iTerm2's app settings" "no ordinary Default"
}

test_reference_refuses_and_writes_nothing_when_it_cannot_read() {
  sandbox
  local out rc
  rm "$ITERM2_PREFS"
  out="$("$ROOT/sync.sh" reference 2>&1)"; rc=$?
  assert_status "$rc" 1 "reference without readable preferences"
  assert_contains "$out" "iTerm2's preferences could not be read" "message"
  assert_not_contains "$out" "Traceback" "error trace"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo changed"
  defaults_stand_in "$HOME/.."
  prefs_edit 'd["New Bookmarks"] = [p for p in d["New Bookmarks"] if p.get("Is Dynamic Profile")]'
  out="$("$ROOT/sync.sh" reference 2>&1)"; rc=$?
  assert_status "$rc" 1 "reference without a Default profile"
  assert_contains "$out" "no profile named \"Default\"" "message"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo changed"
}

test_status_reports_missing_reference_files() {
  sandbox
  rm -f "$ROOT/$PARENT_REL" "$ROOT/$APP_REL"
  assert_eq "$(reference_block)" "  MISSING  $PARENT_REL -> ./sync.sh reference"$'\n'"  MISSING  $APP_REL -> ./sync.sh reference" "missing files"
}

# No command writes the reference settings, or any preference, to a Mac: both only export.
test_reference_and_status_only_read_the_preferences() {
  sandbox; link_home
  "$ROOT/sync.sh" reference >/dev/null 2>&1 || fail "reference failed"
  "$ROOT/sync.sh" status >/dev/null || fail "status failed"
  local t
  for t in sprite node phosphor suramar sakura; do "$ROOT/sync.sh" push "$t" >/dev/null || fail "push $t"; done
  "$ROOT/sync.sh" pull sprite >/dev/null || fail "pull failed"
  local calls; calls="$(sort -u "$DEFAULTS_CALLS")"
  assert_eq "$calls" "defaults export com.googlecode.iterm2 -" "calls to defaults"
}

test_reference_is_a_subcommand_of_the_tool_and_takes_no_theme() {
  sandbox
  local out rc
  out="$(tool --help)"
  assert_contains "$out" "reference" "the help lists reference"
  out="$(tool reference 2>&1)" || fail "terminal-themes reference failed: $out"
  assert_contains "$out" "$PARENT_REL" "terminal-themes reference names what it wrote"
  out="$("$ROOT/sync.sh" reference sprite 2>&1)"; rc=$?
  assert_status "$rc" 2 "./sync.sh reference with a theme"
  assert_contains "$out" "usage:" "usage"
}

run_tests
