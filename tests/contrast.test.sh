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
  assert_contains "$out" "profile: $ROOT/themes/sprite/profile.json"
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

run_tests
