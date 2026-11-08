#!/usr/bin/env bash
# Seam 3: interactive shell startup picks the theme's Starship config, and `starship prompt` renders it.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# shell_prompt [VAR=value...]: the prompt line 1 an interactive bash (the repo's bashrc) would draw,
# run in a fresh git repo on branch main. Prints starship's stderr after a line "--stderr--".
shell_prompt() {
  local work="$TMP_BASE/work.$RANDOM"
  mkdir -p "$work/lockpaw" && git -C "$work/lockpaw" init -q -b main
  (cd "$work/lockpaw" && env -u ITERM_PROFILE -u WT_PROFILE_ID -u STARSHIP_CONFIG "$@" HOME="$HOME" TERM=xterm-256color \
    bash --noprofile --rcfile "$HOME/.bashrc" -i -c 'starship prompt --status=0 2>"$HOME/stderr"' 2>/dev/null)
  echo "--stderr--"; cat "$HOME/stderr"
}

# render CONFIG [args]: `starship prompt` with one config, in a fresh git repo on branch main.
render() {
  local config="$1"; shift
  local work="$TMP_BASE/work.$RANDOM"
  mkdir -p "$work/lockpaw" && git -C "$work/lockpaw" init -q -b main
  # -u STARSHIP_SHELL: an interactive shell exports it, and Starship then doubles backslashes for bash's PS1.
  (cd "$work/lockpaw" && env -u STARSHIP_SHELL STARSHIP_CONFIG="$config" TERM=xterm-256color starship prompt "$@" 2>"$TMP_BASE/stderr")
  echo "--stderr--"; cat "$TMP_BASE/stderr"
}

# wt_guid THEME: the theme's Windows Terminal profile GUID, as recorded in install.sh.
wt_guid() { sed -nE "s/^${1^^}_WT_GUID='([^']*)'.*/\1/p" "$ROOT/install.sh"; }

strip_sgr() { sed -E $'s/\x1b\\[[0-9;:]*m//g; s/\\\\\\[|\\\\\\]//g'; }

# Starship on Windows writes paths with backslashes.
SEP=/; if on_windows; then SEP='\'; fi

# The fallback prompt comes from ~/.config/starship.toml. Starship on Windows looks for it in the
# Windows user profile, not in HOME, so the sandbox HOME cannot stand in for it there.
needs_home_config() {
  if on_windows; then skip "Starship on Windows reads ~/.config/starship.toml from the user profile, not the sandbox HOME"; fi
}

test_shell_without_iterm_profile_uses_phosphor_prompt() {
  needs_home_config
  sandbox; link_home
  local out; out="$(shell_prompt | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_not_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_another_profile_uses_phosphor_prompt() {
  needs_home_config
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE='Default' | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
}

test_shell_in_an_unrelated_sprite_named_profile_uses_phosphor_prompt() {
  needs_home_config
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE='SPRITE custom' | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_not_contains "$out" " SPRITE "
}

test_shell_in_sprite_profile_uses_sprite_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE='SPRITE Ver.2.21' | strip_sgr)"
  assert_contains "$out" " SPRITE "
  assert_not_contains "$out" " PHOSPHOR "
  out="$(shell_prompt ITERM_PROFILE=SPRITE | strip_sgr)"
  assert_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_sprite_windows_terminal_profile_uses_sprite_prompt() {
  sandbox; link_home
  local guid; guid="$(wt_guid sprite)"
  assert_contains "$guid" "{"
  local out; out="$(shell_prompt WT_PROFILE_ID="$guid" | strip_sgr)"
  assert_contains "$out" " SPRITE "
  assert_not_contains "$out" " PHOSPHOR "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_node_windows_terminal_profile_uses_node_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt WT_PROFILE_ID="$(wt_guid node)" | strip_sgr)"
  assert_contains "$out" "■ NODE"
  assert_not_contains "$out" " PHOSPHOR "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_phosphor_windows_terminal_profile_uses_phosphor_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt WT_PROFILE_ID="$(wt_guid phosphor)" | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_contains "$out" "DIR : "
  assert_not_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_windows_terminal_profile_guid_matches_in_any_case() {
  sandbox; link_home
  local guid; guid="$(wt_guid node)"
  local out; out="$(shell_prompt WT_PROFILE_ID="${guid^^}" | strip_sgr)"
  assert_contains "$out" "■ NODE"
}

test_shell_in_an_unknown_windows_terminal_profile_uses_phosphor_prompt() {
  needs_home_config
  sandbox; link_home
  local out; out="$(shell_prompt WT_PROFILE_ID='{61c54bbd-c2c6-5271-96e7-009a87ff44bf}' | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_not_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_windows_terminal_prompt_follows_the_guid_recorded_in_install_sh() {
  needs_home_config
  sandbox; link_home
  local old new='{00000000-0000-4000-8000-000000000019}'
  old="$(wt_guid sprite)"
  sed -i.bak "s/^SPRITE_WT_GUID='[^']*'/SPRITE_WT_GUID='$new'/" "$ROOT/install.sh" && rm "$ROOT/install.sh.bak"
  local out; out="$(shell_prompt WT_PROFILE_ID="$new" | strip_sgr)"
  assert_contains "$out" " SPRITE "
  out="$(shell_prompt WT_PROFILE_ID="$old" | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_not_contains "$out" " SPRITE "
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
  assert_not_contains "$out" " PHOSPHOR "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_node_prompt_shows_labels_and_no_colonel_line_on_success() {
  sandbox
  local out; out="$(render "$ROOT/themes/node/starship.toml" --status=0 | strip_sgr)"
  assert_contains "$out" "■ NODE"
  assert_contains "$out" "DIR : …${SEP}lockpaw"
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

test_shell_in_phosphor_profile_uses_phosphor_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE=PHOSPHOR | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_contains "$out" "DIR : "
  assert_not_contains "$out" " SPRITE "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_phosphor_prompt_shows_labels_and_no_lockout_line_on_success() {
  sandbox
  local out; out="$(render "$ROOT/themes/phosphor/starship.toml" --status=0 | strip_sgr)"
  assert_contains "$out" " PHOSPHOR "
  assert_contains "$out" "DIR : …${SEP}lockpaw"
  assert_contains "$out" "BRANCH : main"
  assert_contains "$out" "▮"
  assert_not_contains "$out" "LOCKOUT"
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_phosphor_prompt_warns_of_lockout_with_exit_code_on_failure() {
  sandbox
  local out; out="$(render "$ROOT/themes/phosphor/starship.toml" --status=1 | strip_sgr)"
  assert_contains "$out" "!!! WARNING: LOCKOUT IMMINENT !!! [1]"
  out="$(render "$ROOT/themes/phosphor/starship.toml" --status=127 | strip_sgr)"
  assert_contains "$out" "!!! WARNING: LOCKOUT IMMINENT !!! [127]"
}

test_phosphor_prompt_has_one_panel_and_ansi_names_elsewhere() {
  sandbox
  local cfg="$ROOT/themes/phosphor/starship.toml"
  assert_eq "$(grep -cE 'bg:' "$cfg")" "1" "panels (bg:) in PHOSPHOR config"
  assert_eq "$(grep -vE 'bg:|^#' "$cfg" | grep -cE '#[0-9A-Fa-f]{6}')" "0" "fixed hex outside the panel"
}

test_shell_in_suramar_profile_uses_suramar_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt ITERM_PROFILE=SURAMAR | strip_sgr)"
  assert_contains "$out" " SURAMAR "
  assert_contains "$out" "dir "
  assert_not_contains "$out" " PHOSPHOR "
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_shell_in_suramar_windows_terminal_profile_uses_suramar_prompt() {
  sandbox; link_home
  local out; out="$(shell_prompt WT_PROFILE_ID="$(wt_guid suramar)" | strip_sgr)"
  assert_contains "$out" " SURAMAR "
  assert_not_contains "$out" " PHOSPHOR "
}

# The Nerd Font crescent (nf-md-moon_waning_crescent, U+F0F65): SURAMAR's prompt
# character, spelled in its UTF-8 bytes because $'\U...' needs a UTF-8 locale.
NERD_FONT_CRESCENT=$'\xf3\xb0\xbd\xa5'

test_suramar_prompt_shows_lowercase_labels_and_the_nerd_font_crescent_on_success() {
  sandbox
  local out; out="$(render "$ROOT/themes/suramar/starship.toml" --status=0 | strip_sgr)"
  assert_contains "$out" " SURAMAR "
  assert_contains "$out" "dir …${SEP}lockpaw"
  assert_contains "$out" "· branch main"
  assert_contains "$out" "$NERD_FONT_CRESCENT" "Nerd Font crescent"
  assert_not_contains "$out" "Nightwell"
  assert_eq "$(sed -n '/--stderr--/,$p' <<<"$out" | tail -n +2)" "" "starship warnings"
}

test_suramar_prompt_says_the_nightwell_falters_with_exit_code_on_failure() {
  sandbox
  local out; out="$(render "$ROOT/themes/suramar/starship.toml" --status=1 | strip_sgr)"
  assert_contains "$out" "The Nightwell falters [1]"
  out="$(render "$ROOT/themes/suramar/starship.toml" --status=127 | strip_sgr)"
  assert_contains "$out" "The Nightwell falters [127]"
}

test_suramar_prompt_has_one_panel_and_ansi_names_elsewhere() {
  sandbox
  local cfg="$ROOT/themes/suramar/starship.toml"
  assert_eq "$(grep -cE 'bg:' "$cfg")" "1" "panels (bg:) in SURAMAR config"
  assert_eq "$(grep -vE 'bg:|^#' "$cfg" | grep -cE '#[0-9A-Fa-f]{6}')" "0" "fixed hex outside the panel"
}

test_login_shell_without_homebrew_prints_no_error() {
  sandbox; link_home
  local out; out="$(env -u ITERM_PROFILE -u WT_PROFILE_ID HOMEBREW_PREFIX="$TMP_BASE/no-homebrew" HOME="$HOME" TERM=xterm-256color bash -lic exit 2>&1)"
  assert_not_contains "$out" "brew" "login shell output without Homebrew"
}

test_login_shell_runs_brew_shellenv_where_homebrew_is_installed() {
  sandbox; link_home
  local prefix="$TMP_BASE/fake-homebrew"
  mkdir -p "$prefix/bin"
  cat >"$prefix/bin/brew" <<'EOS'
#!/usr/bin/env bash
echo "export FAKE_BREW_SHELLENV='$*'"
EOS
  chmod +x "$prefix/bin/brew"
  local out; out="$(env -u ITERM_PROFILE -u WT_PROFILE_ID HOMEBREW_PREFIX="$prefix" HOME="$HOME" TERM=xterm-256color bash -lic 'echo "ran=[$FAKE_BREW_SHELLENV]"' 2>&1)"
  assert_contains "$out" "ran=[shellenv bash]" "login shell runs brew shellenv bash"
}

run_tests
