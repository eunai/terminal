#!/usr/bin/env bash
# Seam 1 on the Windows Terminal path: ./sync.sh with TERMINAL_APP=windows-terminal against a sample
# settings.json under the sandbox's LOCALAPPDATA. Never touches a real Windows Terminal config.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

wt() { TERMINAL_APP=windows-terminal "$ROOT/sync.sh" "$@"; }

# sample_settings: a settings.json as the person might have it: comments, trailing commas,
# another profile, another scheme and global settings.
sample_settings() {
  mkdir -p "$(dirname "$WT_SETTINGS")"
  cat >"$WT_SETTINGS" <<'EOF'
// Windows Terminal settings (sample)
{
    "$help": "https://aka.ms/terminal-documentation",
    "defaultProfile": "{61c54bbd-c2c6-5271-96e7-009a87ff44bf}",
    "theme": "dark", /* global theme */
    "copyOnSelect": false,
    "profiles": {
        "defaults": { "font": { "size": 12 }, },
        "list": [
            {
                // Windows PowerShell
                "guid": "{61c54bbd-c2c6-5271-96e7-009a87ff44bf}",
                "name": "Windows PowerShell",
                "commandline": "%SystemRoot%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
                "colorScheme": "Campbell",
                "hidden": false,
            },
        ],
    },
    "schemes": [
        {
            "name": "Campbell",
            "foreground": "#CCCCCC", "background": "#0C0C0C", // comment after a value
            "url": "http://example.com/not-a-comment"
        },
    ],
    "actions": [],
}
EOF
}

# settings_get EXPR: a Python expression over the live settings.json `d` (strict JSON: push writes valid JSON).
settings_get() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); print(eval(sys.argv[2]))' "$WT_SETTINGS" "$1"
}
profile_by_name() { echo "[p for p in d['profiles']['list'] if p['name'] == '$1']"; }
scheme_by_name() { echo "[s for s in d['schemes'] if s['name'] == '$1']"; }

test_push_writes_the_theme_and_leaves_other_profiles_schemes_and_globals() {
  sandbox; sample_settings
  wt push sprite >/dev/null || fail "push sprite failed"
  assert_eq "$(settings_get 'd["defaultProfile"], d["theme"], d["copyOnSelect"], d["actions"], d["$help"]')" \
    "('{61c54bbd-c2c6-5271-96e7-009a87ff44bf}', 'dark', False, [], 'https://aka.ms/terminal-documentation')" "globals"
  assert_eq "$(settings_get 'd["profiles"]["defaults"]')" "{'font': {'size': 12}}" "profile defaults"
  assert_eq "$(settings_get "$(profile_by_name 'Windows PowerShell')")" \
    "[{'guid': '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}', 'name': 'Windows PowerShell', 'commandline': '%SystemRoot%\\\\System32\\\\WindowsPowerShell\\\\v1.0\\\\powershell.exe', 'colorScheme': 'Campbell', 'hidden': False}]" "other profile"
  assert_eq "$(settings_get "$(scheme_by_name Campbell)")" \
    "[{'name': 'Campbell', 'foreground': '#CCCCCC', 'background': '#0C0C0C', 'url': 'http://example.com/not-a-comment'}]" "other scheme"
  assert_eq "$(settings_get "$(profile_by_name 'SPRITE Ver.2.21')[0]['colorScheme']")" \
    "{'light': 'SPRITE Light', 'dark': 'SPRITE Dimmed'}" "SPRITE profile's scheme pair"
  assert_eq "$(settings_get "len($(scheme_by_name 'SPRITE Light')), len($(scheme_by_name 'SPRITE Dimmed'))")" "(1, 1)" "SPRITE schemes"
  assert_eq "$(settings_get 'len(d["profiles"]["list"]), len(d["schemes"])')" "(2, 3)" "nothing else added"
}

test_push_suramar_merges_its_profile_and_scheme_and_keeps_the_rest() {
  sandbox; sample_settings
  wt push suramar >/dev/null || fail "push suramar failed"
  assert_eq "$(settings_get 'd["defaultProfile"], d["theme"], d["copyOnSelect"]')" \
    "('{61c54bbd-c2c6-5271-96e7-009a87ff44bf}', 'dark', False)" "globals"
  assert_eq "$(settings_get '[p["name"] for p in d["profiles"]["list"]]')" "['Windows PowerShell', 'SURAMAR']" "profiles"
  assert_eq "$(settings_get '[s["name"] for s in d["schemes"]]')" "['Campbell', 'SURAMAR']" "schemes"
  assert_eq "$(settings_get "$(profile_by_name SURAMAR)[0]['guid']")" "$(sed -nE "s/^SURAMAR_WT_GUID='([^']*)'.*/\1/p" "$ROOT/install.sh")" "GUID recorded in install.sh"
  assert_eq "$(settings_get "$(profile_by_name SURAMAR)[0]['colorScheme']")" "{'light': 'SURAMAR', 'dark': 'SURAMAR'}" "scheme in both modes"
  assert_eq "$(settings_get "$(scheme_by_name SURAMAR)[0]['background'], $(scheme_by_name SURAMAR)[0]['green']")" \
    "('$(json_get "$ROOT/themes/suramar/palette.json" 'd["palette"]["Background Color"]')', '$(json_get "$ROOT/themes/suramar/palette.json" 'd["palette"]["Ansi 2 Color"]')')" "colors from palette.json"
  assert_contains "$(wt status suramar)" "ok       live suramar profile and schemes in settings.json match" "status"
}

test_status_reports_missing_before_push_and_only_ok_after() {
  sandbox; link_home; sample_settings
  local out t
  out="$(wt status)"
  for t in sprite node phosphor suramar; do
    assert_contains "$out" "MISSING  live $t profile or schemes in settings.json (run ./sync.sh push $t)" "$t before push"
  done
  for t in sprite node phosphor suramar; do wt push "$t" >/dev/null || fail "push $t"; done
  out="$(wt status)"
  for t in sprite node phosphor suramar; do
    assert_contains "$out" "$(tr '[:lower:]' '[:upper:]' <<<"$t"):" "theme heading"
    assert_contains "$out" "ok       live $t profile and schemes in settings.json match windows-terminal/$t/profile.json" "$t after push"
  done
  assert_eq "$(grep -vE '^[a-zA-Z].*:$|^  ok ' <<<"$out")" "" "non-ok status lines"
}

test_status_is_missing_without_a_settings_file_and_push_creates_one() {
  sandbox
  assert_contains "$(wt status node)" "MISSING  live node profile" "no settings.json"
  wt push node >/dev/null || fail "push node failed"
  assert_contains "$(wt status node)" "ok       live node profile" "after push"
}

test_build_leaves_committed_files_unchanged() {
  sandbox; sample_settings
  wt push >/dev/null || fail "push without theme failed"
  local t
  for t in sprite node phosphor suramar; do wt push "$t" >/dev/null || fail "push $t"; done
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "build changed committed files"
}

test_push_without_theme_acts_on_sprite_only() {
  sandbox; sample_settings
  wt push >/dev/null || fail "push failed"
  assert_eq "$(settings_get '[p["name"] for p in d["profiles"]["list"]]')" "['Windows PowerShell', 'SPRITE Ver.2.21']" "profiles after push"
}

test_non_ascii_profile_settings_survive_build_and_push() {
  sandbox; sample_settings
  local f="$ROOT/windows-terminal/node/profile.json"
  json_edit "$f" 'd["profiles"][0]["startingDirectory"] = "C:\\Users\\Jos\u00e9"'
  wt push node >/dev/null || fail "push failed"
  local before; before="$(cat "$f")"
  wt push node >/dev/null || fail "second push failed"
  assert_eq "$(cat "$f")" "$before" "repo profile after a second build"
  assert_eq "$(json_get "$f" 'ascii(d["profiles"][0]["startingDirectory"])')" "'C:\\\\Users\\\\Jos\\xe9'" "repo profile"
  assert_eq "$(settings_get "ascii($(profile_by_name NODE)[0]['startingDirectory'])")" "'C:\\\\Users\\\\Jos\\xe9'" "live profile"
}

test_pushing_twice_replaces_the_theme_in_place() {
  sandbox; sample_settings
  wt push node >/dev/null && wt push phosphor >/dev/null && wt push node >/dev/null || fail "push failed"
  assert_eq "$(settings_get '[p["name"] for p in d["profiles"]["list"]]')" "['Windows PowerShell', 'NODE', 'PHOSPHOR']" "profiles"
  assert_eq "$(settings_get '[s["name"] for s in d["schemes"]]')" "['Campbell', 'NODE', 'PHOSPHOR']" "schemes"
}

test_build_names_the_palette_keys_without_a_slot() {
  sandbox; sample_settings
  local out
  out="$(wt push node)"
  assert_contains "$out" "no Windows Terminal slot: Badge Color, Bold Color, Cursor Guide Color, Cursor Text Color, Link Color, Selected Text Color" "NODE"
  assert_not_contains "$out" "Tab Color" "NODE's tab color has a slot"
  out="$(wt push sprite)"
  assert_contains "$out" "Selected Text Color, Tab Color (Light palette)" "SPRITE's Light palette tab color"
}

test_schemes_carry_the_palette_colors() {
  sandbox; sample_settings
  wt push node >/dev/null && wt push sprite >/dev/null || fail "push failed"
  assert_eq "$(settings_get "$(scheme_by_name NODE)[0]")" "{'name': 'NODE', 'foreground': '#AEBAAF', 'background': '#141A16', 'cursorColor': '#5FB27D', 'selectionBackground': '#33443A', 'black': '#0A0D0B', 'red': '#F23F4C', 'green': '#6FAE84', 'yellow': '#ABA67C', 'blue': '#7F9CB0', 'purple': '#A88FA4', 'cyan': '#78A8A2', 'white': '#AEBAAF', 'brightBlack': '#5F6B62', 'brightRed': '#FF5A66', 'brightGreen': '#8CC59E', 'brightYellow': '#C3BE95', 'brightBlue': '#9AB5C8', 'brightPurple': '#C0A8BC', 'brightCyan': '#93C0BA', 'brightWhite': '#DDE6DF'}" "NODE scheme"
  assert_eq "$(settings_get "$(profile_by_name NODE)[0]['colorScheme'], $(profile_by_name NODE)[0]['tabColor']")" "({'light': 'NODE', 'dark': 'NODE'}, '#2C332E')" "NODE profile colors"
  assert_eq "$(settings_get "$(scheme_by_name 'SPRITE Light')[0]['background'], $(scheme_by_name 'SPRITE Dimmed')[0]['background']")" "('#C9CFC2', '#ABB0A5')" "SPRITE Light and Dimmed backgrounds"
}

test_palette_edit_shows_as_unpushed() {
  sandbox; sample_settings
  wt push node >/dev/null
  json_edit "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 1 Color"] = "#123456"'
  assert_contains "$(wt status node)" "DIFFERS  palette.json has unpushed edits -> ./sync.sh push node"
  wt push node >/dev/null || fail "push failed"
  assert_eq "$(settings_get "$(scheme_by_name NODE)[0]['red']")" "#123456" "pushed edit"
}

# Identity: the repo owns each profile's guid and name; fonts and other settings are the person's.
test_profile_identity_guids_recorded_in_install_and_names_match_iterm2() {
  sandbox
  local t up guids=""
  for t in sprite node phosphor suramar; do
    up="$(tr '[:lower:]' '[:upper:]' <<<"$t")"
    local f="$ROOT/windows-terminal/$t/profile.json" guid
    guid="$(json_get "$f" 'd["profiles"][0]["guid"]')"
    [[ "$guid" =~ ^\{[0-9a-f-]{36}\}$ ]] || fail "$t guid format: $guid"
    assert_eq "$guid" "$(grep -o "${up}_WT_GUID='[^']*'" "$ROOT/install.sh" | cut -d"'" -f2)" "$t GUID recorded in install.sh"
    assert_eq "$(json_get "$f" 'd["profiles"][0]["name"]')" "$(json_get "$ROOT/iterm2/$t/profile.json" 'p["Name"]')" "$t name matches iTerm2"
    guids+="$guid "
  done
  assert_eq "$(tr ' ' '\n' <<<"$guids" | sort -u | grep -c .)" "4" "distinct GUIDs"
}

test_no_profile_carries_trigger_keys() {
  sandbox
  local f
  for f in "$ROOT"/windows-terminal/*/profile.json; do
    assert_eq "$(json_get "$f" '[k for k in d["profiles"][0] if "trigger" in k.lower()]')" "[]" "$f"
  done
}

test_push_refuses_a_settings_file_it_cannot_read_and_leaves_it() {
  sandbox; sample_settings
  printf '{ "profiles": { "list": [ ' >>"$WT_SETTINGS"
  local before out; before="$(cat "$WT_SETTINGS")"
  out="$(wt push node 2>&1)"
  assert_status $? 1 "push"
  assert_contains "$out" "is not valid JSON" "message"
  assert_not_contains "$out" "have changes" "not taken for a Settings edit"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json"
  assert_contains "$(wt status node 2>/dev/null)" "BROKEN   settings.json is not valid JSON" "status"
  wt pull node >/dev/null 2>&1
  assert_status $? 1 "pull"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json after pull"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo after pull"
}

# A comment left open to the end of the file is a parse error, not a comment that ends the file.
test_push_refuses_an_unterminated_block_comment_and_leaves_settings_unchanged() {
  sandbox; sample_settings
  printf '/* unfinished\n' >>"$WT_SETTINGS"
  cp "$WT_SETTINGS" "$HOME/before.json"
  local out; out="$(wt push node 2>&1)"
  assert_status $? 1 "push"
  assert_contains "$out" "unterminated /* comment" "message"
  assert_same_file "$WT_SETTINGS" "$HOME/before.json" "settings.json"
  assert_contains "$(wt status node 2>/dev/null)" "BROKEN   settings.json is not valid JSON" "status"
}

# A comment between two numbers separates them: 1/*x*/2 is two tokens, so not JSON.
test_push_refuses_tokens_split_by_a_block_comment_and_leaves_settings_unchanged() {
  sandbox; sample_settings
  sed -i.bak 's|"copyOnSelect": false,|"copyOnSelect": 1/*x*/2,|' "$WT_SETTINGS" && rm -f "$WT_SETTINGS.bak"
  cp "$WT_SETTINGS" "$HOME/before.json"
  local out; out="$(wt push node 2>&1)"
  assert_status $? 1 "push"
  assert_contains "$out" "is not valid JSON" "message"
  assert_same_file "$WT_SETTINGS" "$HOME/before.json" "settings.json"
}

# Comment markers inside strings (URLs, paths, globs) are text, not comments.
test_push_keeps_comment_markers_inside_strings() {
  sandbox; sample_settings
  sed -i.bak 's|"actions": \[\],|"actions": [], "startupActions": "a /* b */ c // d \\" /* e",|' "$WT_SETTINGS" && rm -f "$WT_SETTINGS.bak"
  wt push node >/dev/null || fail "push failed"
  assert_eq "$(settings_get 'd["startupActions"]')" 'a /* b */ c // d " /* e' "string with comment markers"
}

# settings_edit STATEMENT: run a Python statement over the live settings.json `d` and save it, as a
# Settings edit in Windows Terminal would.
settings_edit() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); exec(sys.argv[2]); open(sys.argv[1],"w",encoding="utf-8",newline="\n").write(json.dumps(d, indent=4)+"\n")' "$WT_SETTINGS" "$1"
}

test_pull_brings_a_settings_edit_into_the_repo_and_status_is_ok_after() {
  sandbox; link_home; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(profile_by_name NODE)[0]['font']['size'] = 21; $(scheme_by_name NODE)[0]['red'] = '#a1b2c3'"
  wt pull node >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/windows-terminal/node/profile.json" 'd["profiles"][0]["font"]["size"]')" "21" "non-color key in the repo profile"
  assert_eq "$(json_get "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 1 Color"]')" "#A1B2C3" "color in palette.json"
  assert_eq "$(grep -vE '^[a-zA-Z].*:$|^  ok ' <<<"$(wt status node)")" "" "non-ok status lines after pull"
}


test_status_says_push_after_a_repo_edit_and_pull_after_a_settings_edit() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  json_edit "$ROOT/windows-terminal/node/profile.json" 'd["profiles"][0]["opacity"] = 80'
  assert_contains "$(wt status node)" "DIFFERS  windows-terminal/node/profile.json has unpushed edits -> ./sync.sh push node" "repo edit"
  wt push node >/dev/null || fail "push of the repo edit failed"
  assert_contains "$(wt status node)" "ok       live node profile" "after push"
  settings_edit "$(profile_by_name NODE)[0]['opacity'] = 70"
  assert_contains "$(wt status node)" "DIFFERS  live node profile or schemes in settings.json changed (edited in Windows Terminal Settings?) -> ./sync.sh pull node" "settings edit"
}

# Before the first push or pull there is no snapshot; the committed repo file stands in for it.
test_status_before_any_sync_compares_with_the_committed_profile() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  rm -f "$(git -C "$ROOT" rev-parse --absolute-git-dir)"/node-*last-sync*.json
  settings_edit "$(scheme_by_name NODE)[0]['red'] = '#123456'"
  assert_contains "$(wt status node)" "-> ./sync.sh pull node" "settings edit without a snapshot"
}

test_push_refuses_over_a_settings_edit_and_changes_nothing() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(scheme_by_name NODE)[0]['red'] = '#123456'"
  local before out; before="$(cat "$WT_SETTINGS")"
  out="$(wt push node 2>&1)"
  assert_status $? 1 "push"
  assert_contains "$out" "live node profile or schemes in settings.json have changes that are not in windows-terminal/node/profile.json" "message"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo"
}


test_pull_refuses_when_palette_has_unpushed_edits_and_changes_nothing() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(scheme_by_name NODE)[0]['red'] = '#123456'"
  json_edit "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 2 Color"] = "#654321"'
  local before repo out; before="$(cat "$WT_SETTINGS")"; repo="$(git -C "$ROOT" status --porcelain)"
  out="$(wt pull node 2>&1)"
  assert_status $? 1 "pull"
  assert_contains "$out" "themes/node/palette.json has unpushed edits and pull would replace them." "message"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "$repo" "repo"
  assert_eq "$(json_get "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 2 Color"]')" "#654321" "palette edit kept"
}

test_pull_without_theme_acts_on_sprite_and_maps_both_schemes() {
  sandbox; sample_settings
  wt push sprite >/dev/null && wt push node >/dev/null || fail "push failed"
  settings_edit "$(scheme_by_name 'SPRITE Light')[0]['blue'] = '#102030'; $(scheme_by_name 'SPRITE Dimmed')[0]['blue'] = '#405060'; $(scheme_by_name NODE)[0]['red'] = '#123456'"
  wt pull >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/themes/sprite/palette.json" 'd["light"]["Ansi 4 Color"], d["dark"]["Ansi 4 Color"]')" "('#102030', '#405060')" "SPRITE Light and Dimmed palettes"
  assert_eq "$(git -C "$ROOT" status --porcelain themes/node windows-terminal/node)" "" "NODE untouched"
  assert_contains "$(wt status node)" "-> ./sync.sh pull node" "NODE's Settings edit still waits"
}

test_pull_changes_only_the_edited_palette_key_and_leaves_other_settings() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(scheme_by_name NODE)[0]['red'] = '#123456'"
  wt pull node >/dev/null || fail "pull failed"
  assert_eq "$(git -C "$ROOT" diff -U0 themes/node/palette.json | grep '^[-+] ')" \
    "-    \"Ansi 1 Color\": \"#F23F4C\","$'\n'"+    \"Ansi 1 Color\": \"#123456\"," "palette.json diff"
  assert_eq "$(git -C "$ROOT" status --porcelain)" " M themes/node/palette.json"$'\n'" M windows-terminal/node/profile.json" "files changed by pull"
  assert_eq "$(settings_get 'd["defaultProfile"], d["theme"], d["copyOnSelect"], d["actions"], d["profiles"]["defaults"]')" \
    "('{61c54bbd-c2c6-5271-96e7-009a87ff44bf}', 'dark', False, [], {'font': {'size': 12}})" "globals"
  assert_eq "$(settings_get "$(profile_by_name 'Windows PowerShell')[0]['colorScheme'], $(scheme_by_name Campbell)")" \
    "('Campbell', [{'name': 'Campbell', 'foreground': '#CCCCCC', 'background': '#0C0C0C', 'url': 'http://example.com/not-a-comment'}])" "other profile and scheme"
  assert_eq "$(settings_get 'len(d["profiles"]["list"]), len(d["schemes"])')" "(2, 2)" "nothing added"
}

test_pull_without_a_live_theme_fails_and_changes_nothing() {
  sandbox; sample_settings
  local out; out="$(wt pull node 2>&1)"
  assert_status $? 1 "pull"
  assert_contains "$out" "no live node profile or schemes" "message"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo"
}


# A Settings edit may rename or delete the theme's scheme while the profile carries other edits.
test_a_settings_edit_that_drops_a_scheme_is_pulled_not_pushed_over() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(profile_by_name NODE)[0]['font']['size'] = 21; $(scheme_by_name NODE)[0]['name'] = 'NODE copy'"
  assert_contains "$(wt status node)" "-> ./sync.sh pull node" "status"
  local before; before="$(cat "$WT_SETTINGS")"
  wt push node >/dev/null 2>&1
  assert_status $? 1 "push"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json after the refused push"
  wt pull node >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/windows-terminal/node/profile.json" 'd["profiles"][0]["font"]["size"]')" "21" "profile edit pulled"
  assert_eq "$(settings_get "len($(scheme_by_name NODE)), len($(scheme_by_name 'NODE copy'))")" "(1, 1)" "NODE scheme restored, the renamed copy left"
  assert_eq "$(git -C "$ROOT" status --porcelain themes/node)" "" "palette.json unchanged"
  assert_contains "$(wt status node)" "ok       live node profile" "status after pull"
}


# Windows Terminal accepts #rgb; palette.json holds #RRGGBB, which iTerm2's build needs.
test_pull_expands_short_hex_colors() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(scheme_by_name NODE)[0]['red'] = '#abc'; $(profile_by_name NODE)[0]['tabColor'] = '#123'"
  wt pull node >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 1 Color"], d["palette"]["Tab Color"]')" "('#AABBCC', '#112233')" "palette"
  TERMINAL_APP=iterm2 "$ROOT/sync.sh" push node >/dev/null || fail "iTerm2 push of the pulled palette"
}

test_pull_refuses_a_color_it_cannot_read_and_changes_nothing() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(scheme_by_name NODE)[0]['red'] = 'reddish'"
  local out; out="$(wt pull node 2>&1)"
  assert_status $? 1 "pull"
  assert_contains "$out" "'reddish' is not a #RRGGBB or #RGB color" "message"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo"
}

# A profile's own foreground, background, cursor or selection color overrides its scheme.
test_pull_moves_profile_color_overrides_into_the_palette() {
  sandbox; sample_settings
  wt push sprite >/dev/null || fail "push failed"
  settings_edit "$(profile_by_name 'SPRITE Ver.2.21')[0]['foreground'] = '#111111'"
  wt pull sprite >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/themes/sprite/palette.json" 'd["light"]["Foreground Color"], d["dark"]["Foreground Color"]')" "('#111111', '#111111')" "both SPRITE palettes"
  assert_eq "$(json_get "$ROOT/windows-terminal/sprite/profile.json" '"foreground" in d["profiles"][0]')" "False" "override left in the repo profile"
  assert_eq "$(settings_get "'foreground' in $(profile_by_name 'SPRITE Ver.2.21')[0]")" "False" "override left in settings.json"
  assert_contains "$(wt status sprite)" "ok       live sprite profile" "status after pull"
}

# Choosing another scheme for the theme's profile in Settings changes the theme's colors.
test_pull_takes_the_colors_of_the_scheme_chosen_in_settings() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "c = dict($(scheme_by_name NODE)[0], name='NODE copy', red='#222222'); d['schemes'].append(c); $(profile_by_name NODE)[0]['colorScheme'] = 'NODE copy'"
  wt pull node >/dev/null || fail "pull failed"
  assert_eq "$(json_get "$ROOT/themes/node/palette.json" 'd["palette"]["Ansi 1 Color"]')" "#222222" "palette"
  assert_eq "$(settings_get "$(profile_by_name NODE)[0]['colorScheme'], $(scheme_by_name NODE)[0]['red']")" "({'light': 'NODE', 'dark': 'NODE'}, '#222222')" "profile back on the theme's scheme, with the chosen colors"
  assert_contains "$(wt status node)" "ok       live node profile" "status after pull"
}


# Built-in schemes (One Half Dark, ...) live in Windows Terminal's defaults.json, not in settings.json.
test_pull_refuses_a_chosen_scheme_settings_json_does_not_define_and_changes_nothing() {
  sandbox; sample_settings
  wt push node >/dev/null || fail "push failed"
  settings_edit "$(profile_by_name NODE)[0]['colorScheme'] = 'One Half Dark'"
  local before out; before="$(cat "$WT_SETTINGS")"
  out="$(wt pull node 2>&1)"
  assert_status $? 1 "pull"
  assert_contains "$out" "the NODE profile uses color scheme 'One Half Dark', which settings.json does not define" "message"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo"
}

run_tests
