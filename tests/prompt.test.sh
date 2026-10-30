#!/usr/bin/env bash
# Seam 3: interactive shell startup picks the theme's Starship config, and `starship prompt` renders it.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# shell_prompt [VAR=value...]: the prompt line 1 an interactive bash (the repo's bashrc) would draw,
# run in a fresh git repo on branch main. Prints starship's stderr after a line "--stderr--".
shell_prompt() {
  local work="$TMP_BASE/work.$RANDOM"
  mkdir -p "$work/lockpaw" && git -C "$work/lockpaw" init -q -b main
  (cd "$work/lockpaw" && env -u ITERM_PROFILE -u STARSHIP_CONFIG "$@" HOME="$HOME" TERM=xterm-256color \
    bash --noprofile --rcfile "$HOME/.bashrc" -i -c 'starship prompt --status=0 2>"$HOME/stderr"' 2>/dev/null)
  echo "--stderr--"; cat "$HOME/stderr"
}

# render CONFIG [args]: `starship prompt` with one config, in a fresh git repo on branch main.
render() {
  local config="$1"; shift
  local work="$TMP_BASE/work.$RANDOM"
  mkdir -p "$work/lockpaw" && git -C "$work/lockpaw" init -q -b main
  (cd "$work/lockpaw" && STARSHIP_CONFIG="$config" TERM=xterm-256color starship prompt "$@" 2>"$TMP_BASE/stderr")
  echo "--stderr--"; cat "$TMP_BASE/stderr"
}

strip_sgr() { sed -E $'s/\x1b\\[[0-9;:]*m//g; s/\\\\\\[|\\\\\\]//g'; }

test_shell_without_iterm_profile_uses_sprite_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt | strip_sgr)"
  assert_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_sprite_profile_uses_sprite_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE='SPRITE Ver.2.21' | strip_sgr)"
  assert_contains "$out" " SPRITE "
}

test_sprite_prompt_renders_without_warnings_and_shows_otacon_on_failure() {
  sandbox
  local out; out="$(render "$ROOT/themes/sprite/starship.toml" --status=1 | strip_sgr)"
  assert_contains "$out" " SPRITE "
  assert_contains "$out" "main"
  assert_contains "$out" "I'm sorry -- you need to take another one. [1]"
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_node_profile_uses_node_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE=NODE | strip_sgr)"
  assert_contains "$out" "■ NODE"
  assert_contains "$out" "DIR : "
  assert_not_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_node_prompt_shows_labels_and_no_colonel_line_on_success() {
  sandbox
  local out; out="$(render "$ROOT/themes/node/starship.toml" --status=0 | strip_sgr)"
  assert_contains "$out" "■ NODE"
  assert_contains "$out" "DIR : …/lockpaw"
  assert_contains "$out" "BRANCH : main"
  assert_contains "$out" "▮"
  assert_not_contains "$out" "Not 'Nerd'"
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_node_prompt_quotes_the_colonel_with_exit_code_on_failure() {
  sandbox
  local out; out="$(render "$ROOT/themes/node/starship.toml" --status=1 | strip_sgr)"
  assert_contains "$out" "Not 'Nerd' -- Node. [1]"
  out="$(render "$ROOT/themes/node/starship.toml" --status=127 | strip_sgr)"
  assert_contains "$out" "Not 'Nerd' -- Node. [127]"
}

test_node_prompt_uses_ansi_names_and_no_panels() {
  sandbox
  local cfg="$ROOT/themes/node/starship.toml"
  assert_eq "$(grep -cE 'bg:' "$cfg")" "0" "panels (bg:) in NODE config"
  assert_eq "$(grep -cE '#[0-9A-Fa-f]{6}' "$cfg")" "0" "fixed hex colors in NODE config"
}

run_tests
