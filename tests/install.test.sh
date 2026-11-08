#!/usr/bin/env bash
# install.sh's Windows branch, run with TERMINAL_APP=windows-terminal on a sandbox copy. Windows' own
# tools (winget, reg) and the macOS tools the branch must not call are stand-ins on PATH that log their
# calls; Windows Terminal's settings.json and the font folders live under the sandbox HOME.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

PHOSPHOR_WT='{e71e1ddd-fac9-43fd-8e9b-c955cd0d8fee}'

# stand_ins: CALLS logs every stand-in call; REGISTRY holds the values `reg add` wrote, so
# `reg query ... /v NAME` finds them. JetBrains Mono Nerd Font Mono is installed system-wide.
stand_ins() {
  STUBS="$HOME/../stubs" CALLS="$HOME/../calls" REGISTRY="$HOME/../registry"
  mkdir -p "$STUBS"; : >"$CALLS"; : >"$REGISTRY"
  export CALLS REGISTRY WINDIR="$HOME/Windows"
  mkdir -p "$WINDIR/Fonts" && : >"$WINDIR/Fonts/JetBrainsMonoNerdFontMono-Regular.ttf"
  local c
  for c in brew defaults launchctl sudo chsh dscl curl winget powershell.exe; do
    printf '#!/usr/bin/env bash\necho "%s $*" >>"$CALLS"\n' "$c" >"$STUBS/$c"
  done
  cat >"$STUBS/reg" <<'EOF'
#!/usr/bin/env bash
echo "reg $*" >>"$CALLS"
case "$1" in
  add) shift; key="$1"; shift
       while [[ $# -gt 0 ]]; do case "$1" in /v) name="$2"; shift 2 ;; /d) data="$2"; shift 2 ;; *) shift ;; esac; done
       echo "$key|$name|$data" >>"$REGISTRY" ;;
  query) grep -qF "$2|$4|" "$REGISTRY" ;;
esac
EOF
  chmod +x "$STUBS"/*
}

install_windows() { TERMINAL_APP=windows-terminal PATH="$STUBS:$PATH" "$ROOT/install.sh" 2>&1; }

settings_get() {
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); print(eval(sys.argv[2]))' "$WT_SETTINGS" "$1"
}

test_windows_install_makes_phosphor_the_default_profile_and_follows_the_system_theme() {
  sandbox; stand_ins
  mkdir -p "$(dirname "$WT_SETTINGS")"
  cat >"$WT_SETTINGS" <<'EOF'
{
    // the person's own settings
    "defaultProfile": "{61c54bbd-c2c6-5271-96e7-009a87ff44bf}",
    "theme": "dark",
    "copyOnSelect": true,
    "profiles": { "list": [ { "guid": "{61c54bbd-c2c6-5271-96e7-009a87ff44bf}", "name": "Windows PowerShell" }, ] },
}
EOF
  local out; out="$(install_windows)" || fail "install failed: $out"
  assert_eq "$(settings_get 'd["defaultProfile"], d["theme"], d["copyOnSelect"]')" "('$PHOSPHOR_WT', 'system', True)" "global settings"
  assert_eq "$(settings_get '[p["name"] for p in d["profiles"]["list"]]')" "['Windows PowerShell', 'NODE', 'PHOSPHOR', 'SPRITE Ver.2.21', 'SURAMAR']" "every theme pushed"
}

test_windows_install_links_into_the_repo_and_runs_no_macos_step() {
  sandbox; stand_ins
  local out; out="$(install_windows)" || fail "install failed: $out"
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
  assert_eq "$(grep -E '^(brew|defaults|launchctl|sudo|chsh|dscl|curl) ' "$CALLS")" "" "macOS tools called"
  [[ ! -e "$HOME/Library" ]] || fail "install made iTerm2 folders: $(find "$HOME/Library")"
  [[ ! -e "$HOME/.iterm2_shell_integration.bash" ]] || fail "install fetched iTerm2 shell integration"
}

test_windows_install_keeps_git_hooks_set_as_a_relative_or_an_absolute_path() {
  sandbox; stand_ins
  local value out stored
  for value in githooks "$ROOT/githooks"; do
    git -C "$ROOT" config core.hooksPath "$value"
    stored="$(git -C "$ROOT" config core.hooksPath)"   # Git for Windows may store /c/... as C:/...
    out="$(install_windows)" || fail "install failed: $out"
    assert_eq "$(git -C "$ROOT" config core.hooksPath)" "$stored" "core.hooksPath kept"
    assert_not_contains "$out" "set core.hooksPath" "install with core.hooksPath=$value"
  done
}

test_windows_install_sets_git_hooks_set_to_another_folder() {
  sandbox; stand_ins
  mkdir -p "$ROOT/other"
  git -C "$ROOT" config core.hooksPath "$ROOT/other"
  local out; out="$(install_windows)" || fail "install failed: $out"
  assert_eq "$(git -C "$ROOT" config core.hooksPath)" "githooks" "core.hooksPath"
  assert_contains "$out" "set core.hooksPath to githooks" "install output"
}

# without_starship: set PATH_NO_STARSHIP to PATH minus every folder holding starship; the tools the
# tests need from those folders (Homebrew's bash, python3 or python, git) stay reachable through links.
without_starship() {
  local keep="$HOME/../keep" dir tool out=()
  mkdir -p "$keep"
  IFS=: read -ra dirs <<<"$PATH"
  for dir in "${dirs[@]}"; do
    if [[ -x "$dir/starship" || -x "$dir/starship.exe" ]]; then
      for tool in bash python3 python py git; do
        [[ -x "$dir/$tool" && ! -e "$keep/$tool" ]] && ln -s "$dir/$tool" "$keep/$tool"
      done
    else
      out+=("$dir")
    fi
  done
  PATH_NO_STARSHIP="$keep:$(IFS=:; echo "${out[*]}")"
}

test_windows_install_adds_starship_with_winget_when_missing() {
  sandbox; stand_ins; without_starship
  export PROGRAMFILES="$HOME/Program Files"
  local out; out="$(TERMINAL_APP=windows-terminal PATH="$STUBS:$PATH_NO_STARSHIP" "$ROOT/install.sh" 2>&1)" || fail "install failed: $out"
  assert_contains "$(grep '^winget ' "$CALLS")" "winget install --id Starship.Starship --exact" "winget call"
}

test_windows_install_leaves_an_installed_starship() {
  sandbox; stand_ins
  local out; out="$(install_windows)" || fail "install failed: $out"
  assert_contains "$out" "ok Starship" "report"
  assert_eq "$(grep -c '^winget ' "$CALLS")" "0" "winget calls"
}

FONTS_KEY='HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts'

test_windows_install_adds_share_tech_mono_as_a_user_font() {
  sandbox; stand_ins
  local out; out="$(install_windows)" || fail "install failed: $out"
  local font="$LOCALAPPDATA/Microsoft/Windows/Fonts/ShareTechMono-Regular.ttf"
  assert_same_file "$font" "$ROOT/windows-terminal/fonts/ShareTechMono-Regular.ttf" "user font file"
  assert_contains "$(cat "$REGISTRY")" "$FONTS_KEY|Share Tech Mono (TrueType)|" "registered for the user"
  assert_contains "$(grep -F 'Share Tech Mono' "$REGISTRY")" "ShareTechMono-Regular.ttf" "registered path"
}

test_windows_install_reports_a_missing_nerd_font_without_installing_it() {
  sandbox; stand_ins
  rm "$WINDIR/Fonts/JetBrainsMonoNerdFontMono-Regular.ttf"
  local out; out="$(install_windows)" || fail "install failed: $out"
  assert_contains "$out" "MISSING  JetBrains Mono Nerd Font Mono" "report"
  assert_contains "$out" "winget install DEVCOM.JetBrainsMonoNerdFont" "how to install it"
  assert_eq "$(grep -c JetBrains "$CALLS")" "0" "install tried to install it"
}

test_windows_install_a_second_time_changes_nothing_and_status_is_all_ok() {
  sandbox; stand_ins
  install_windows >/dev/null || fail "first install failed"
  local before registry out; before="$(cat "$WT_SETTINGS")"; registry="$(cat "$REGISTRY")"
  out="$(install_windows)" || fail "second install failed: $out"
  assert_eq "$(grep -E '^ +(linked|moved|added|set) ' <<<"$out")" "" "second install made changes"
  assert_contains "$out" "    ok Share Tech Mono" "font ok"
  assert_eq "$(cat "$WT_SETTINGS")" "$before" "settings.json"
  assert_eq "$(cat "$REGISTRY")" "$registry" "registry"
  assert_eq "$(git -C "$ROOT" status --porcelain)" "" "repo"
  out="$(TERMINAL_APP=windows-terminal "$ROOT/sync.sh" status)"
  assert_eq "$(grep -vE '^[a-zA-Z].*:$|^  ok ' <<<"$out")" "" "non-ok status lines"
}

# Install sets the global settings once; a later Settings edit to them wins over a re-run.
test_windows_install_again_keeps_global_settings_changed_in_settings() {
  sandbox; stand_ins
  install_windows >/dev/null || fail "first install failed"
  json_edit "$WT_SETTINGS" 'd["defaultProfile"]="{b28a8902-9bff-412e-8014-bb640be8b9a3}"; d["theme"]="dark"'
  local out; out="$(install_windows)" || fail "second install failed: $out"
  assert_eq "$(settings_get 'd["defaultProfile"], d["theme"]')" "('{b28a8902-9bff-412e-8014-bb640be8b9a3}', 'dark')" "global settings"
  assert_contains "$out" "    ok global settings were set once" "report"
}

test_windows_install_loads_share_tech_mono_into_the_session() {
  sandbox; stand_ins
  local out; out="$(install_windows)" || fail "install failed: $out"
  local call; call="$(grep '^powershell.exe ' "$CALLS")"
  assert_contains "$call" "-File" "runs a script"
  assert_contains "$call" "load-font.ps1" "the font loader"
  assert_contains "$call" "ShareTechMono-Regular.ttf" "the installed font"
  install_windows >/dev/null || fail "second install failed"
  assert_eq "$(grep -c '^powershell.exe ' "$CALLS")" "1" "loaded again on the second run"
}

# Without Developer Mode (or with MSYS's default), Git Bash's `ln -s` copies instead of linking.
test_windows_install_stops_before_linking_when_ln_copies() {
  sandbox; stand_ins
  printf '#!/usr/bin/env bash\n[[ "$1" == -s ]] && shift\ncp -R "$1" "$2"\n' >"$STUBS/ln"; chmod +x "$STUBS/ln"
  local out; out="$(install_windows)"
  assert_status $? 1 "install"
  assert_contains "$out" "cannot make native symbolic links" "message"
  assert_contains "$out" "Developer Mode" "how to fix"
  local f
  for f in .bash_profile .bashrc .config/starship.toml .claude/themes/terminal.json; do
    [[ ! -e "$HOME/$f" ]] || fail "install left $f"
  done
  [[ ! -e "$WT_SETTINGS" ]] || fail "install went on to Windows Terminal"
}

test_macos_install_keeps_its_steps_and_runs_no_windows_step() {
  sandbox; stand_ins
  local out; out="$(TERMINAL_APP=iterm2 PATH="$STUBS:$PATH" "$ROOT/install.sh" 2>&1)" || fail "install failed: $out"
  assert_contains "$(cat "$CALLS")" "brew list --formula starship" "Homebrew step"
  assert_contains "$(cat "$CALLS")" "defaults write com.googlecode.iterm2 Default Bookmark Guid -string 66417556-39F6-45DE-AB0B-B4DB2A94DB55" "default profile"
  assert_eq "$(readlink "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py")" "$ROOT/auto-swatches/hex_sgr.py" "AutoLaunch link"
  assert_eq "$(readlink "$HOME/.claude/themes/terminal.json")" "$ROOT/claude-code/terminal.json" "Claude Code theme link"
  [[ -f "$LIVE_DIR/phosphor.json" ]] || fail "PHOSPHOR not pushed to iTerm2"
  [[ -f "$LIVE_DIR/suramar.json" ]] || fail "SURAMAR not pushed to iTerm2"
  assert_eq "$(grep -E '^(winget|reg) ' "$CALLS")" "" "Windows tools called"
  [[ ! -e "$WT_SETTINGS" ]] || fail "install wrote Windows Terminal's settings.json"
  [[ ! -e "$LOCALAPPDATA" ]] || fail "install wrote under LOCALAPPDATA"
}

run_tests
