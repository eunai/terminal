#!/usr/bin/env bash
# Seam 2: the contrast checker, per theme, against each theme's profile.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# graded_lines OUTPUT: lines carrying a grade (ok or LOW).
graded_lines() { grep -E '  (ok|LOW)' <<<"$1"; }

test_every_theme_grades_ok() {
  sandbox
  local t out
  for t in "$ROOT"/themes/*/; do
    t="$(basename "$t")"
    "$ROOT/sync.sh" push "$t" >/dev/null
    out="$(python3 -I "$ROOT/tools/contrast.py" "$t")" || fail "contrast.py $t exited non-zero"
    assert_contains "$out" "theme: $t"
    [[ -n "$(graded_lines "$out")" ]] || fail "$t: no graded lines"
    assert_not_contains "$out" "LOW" "$t grades"
  done
}

test_no_theme_means_sprite() {
  sandbox
  "$ROOT/sync.sh" push >/dev/null
  local out; out="$(python3 -I "$ROOT/tools/contrast.py")"
  assert_contains "$out" "theme: sprite"
  assert_contains "$out" "== Light  background #C9CFC2"
  assert_contains "$out" "== Dark  background #ABB0A5"
  assert_contains "$out" "== Starship panels"
}

test_unpushed_profile_is_graded_from_the_repo() {
  sandbox
  local out; out="$(python3 -I "$ROOT/tools/contrast.py" sprite)" || fail "exit status"
  assert_contains "$out" "profile: $ROOT/iterm2/sprite/profile.json"
}

test_bad_palette_value_grades_low() {
  sandbox
  json_edit "$ROOT/themes/sprite/palette.json" 'd["light"]["Ansi 2 Color"] = "#B0B8A8"'
  "$ROOT/sync.sh" push sprite >/dev/null
  local out; out="$(python3 -I "$ROOT/tools/contrast.py" sprite)"
  assert_contains "$out" "Ansi 2 Color       #B0B8A8"
  assert_contains "$(grep 'Ansi 2 Color       #B0B8A8' <<<"$out")" "LOW (target 4.5)"
}

test_unknown_theme_fails() {
  sandbox
  python3 -I "$ROOT/tools/contrast.py" nerd >/dev/null 2>&1
  [[ $? -ne 0 ]] || fail "exit status 0"
}

test_node_grades_one_palette_and_no_panels() {
  sandbox
  "$ROOT/sync.sh" push node >/dev/null
  local out; out="$(python3 -I "$ROOT/tools/contrast.py" node)" || fail "exit status"
  assert_eq "$(grep -c '^== ' <<<"$out")" "1" "sections"
  assert_contains "$out" "== NODE palette  background "
  assert_contains "$out" "Ansi 7 Color "
  assert_not_contains "$(grep 'Ansi 7 Color' <<<"$out")" "no target" "ANSI 7 is text on a dark background"
}

test_phosphor_grades_one_palette_and_its_one_panel() {
  sandbox
  "$ROOT/sync.sh" push phosphor >/dev/null
  local out; out="$(python3 -I "$ROOT/tools/contrast.py" phosphor)" || fail "exit status"
  assert_contains "$out" "== PHOSPHOR palette  background #120D06"
  assert_contains "$out" "== Starship panels"
  assert_eq "$(grep -c ' on #' <<<"$out")" "1" "panels"
  assert_not_contains "$out" "LOW" "grades"
}

test_suramar_grades_one_mid_dark_palette_and_its_one_panel() {
  sandbox
  "$ROOT/sync.sh" push suramar >/dev/null
  local out; out="$(python3 -I "$ROOT/tools/contrast.py" suramar)" || fail "exit status: $out"
  assert_eq "$(grep -c '^== .* background' <<<"$out")" "1" "palettes"
  assert_contains "$out" "== SURAMAR palette  background #282E57"
  assert_not_contains "$(grep 'Ansi 7 Color' <<<"$out")" "no target" "ANSI 7 is text on the mid-dark background"
  assert_contains "$out" "== Starship panels"
  assert_eq "$(grep -c ' on #' <<<"$out")" "1" "panels"
  assert_not_contains "$out" "LOW" "grades"
}

test_sakura_grades_one_dark_palette_and_its_one_panel() {
  sandbox
  "$ROOT/sync.sh" push sakura >/dev/null
  local out; out="$(python3 -I "$ROOT/tools/contrast.py" sakura)" || fail "exit status: $out"
  assert_eq "$(grep -c '^== .* background' <<<"$out")" "1" "palettes"
  assert_contains "$out" "== SAKURA palette  background #1A1418"
  assert_not_contains "$(grep 'Ansi 7 Color' <<<"$out")" "no target" "ANSI 7 is text on the dark background"
  assert_contains "$out" "== Starship panels"
  assert_eq "$(grep -c ' on #' <<<"$out")" "1" "panels"
  assert_contains "$(grep ' on #' <<<"$out")" "#1A1418 on #FF8FA8" "the SAKURA tag panel"
  assert_not_contains "$out" "LOW" "grades"
}

test_build_tool_and_contrast_print_the_same_unknown_theme_message() {
  sandbox
  local build contrast
  build="$(python3 -I "$ROOT/iterm2/build.py" build nerd 2>&1)" && fail "build.py exit status 0"
  contrast="$(python3 -I "$ROOT/tools/contrast.py" nerd 2>&1)" && fail "contrast.py exit status 0"
  assert_eq "$build" "unknown theme 'nerd'; themes: node phosphor sakura sprite suramar" "build.py message"
  assert_eq "$contrast" "$build" "contrast.py message"
}

test_tools_import_the_theme_module_isolated_from_a_folder_outside_the_repo() {
  sandbox
  local out
  cd "$HOME" || return
  out="$(python3 -I "$ROOT/iterm2/build.py" build node 2>&1)" || fail "build.py: $out"
  assert_contains "$out" "built iterm2/node/profile.json and NODE.itermcolors from palette.json"
  out="$(python3 -I "$ROOT/tools/contrast.py" node 2>&1)" || fail "contrast.py: $out"
  assert_contains "$out" "== NODE palette  background "
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "committed files changed"
}

run_tests
