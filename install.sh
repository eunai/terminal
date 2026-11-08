#!/usr/bin/env bash
# Bootstrap the screen terminal themes and shell environment: on a Mac (iTerm2) from Terminal, on a
# Windows PC (Windows Terminal) from Git Bash. Safe to re-run: each step checks first.
# Steps that need sudo are printed before they run. TERMINAL_APP=iterm2|windows-terminal picks the
# platform's branch instead of the platform, as ./sync.sh does and as the tests do.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASH5=/opt/homebrew/bin/bash
SPRITE_GUID=5B21D0C0-0221-4A11-9E00-07AC0D000221   # iterm2/sprite/profile.json; picked per window
NODE_GUID=986EFFD6-46A2-4E2A-A4B8-7548F4127980     # iterm2/node/profile.json; picked per window
PHOSPHOR_GUID=66417556-39F6-45DE-AB0B-B4DB2A94DB55 # iterm2/phosphor/profile.json; the default profile
SURAMAR_GUID=CF03E61F-AD82-49EF-B2C5-F8581BEBD05F  # iterm2/suramar/profile.json; picked per window
SPRITE_WT_GUID='{b28a8902-9bff-412e-8014-bb640be8b9a3}'   # windows-terminal/sprite/profile.json
NODE_WT_GUID='{86c03665-c316-45e1-82e5-02be01627b92}'     # windows-terminal/node/profile.json
PHOSPHOR_WT_GUID='{e71e1ddd-fac9-43fd-8e9b-c955cd0d8fee}' # windows-terminal/phosphor/profile.json; the default profile
SURAMAR_WT_GUID='{ada026ce-f9c9-4180-a9d6-c8511cb95a86}'  # windows-terminal/suramar/profile.json
LAUNCHD_PATH=/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

step() { printf '\n==> %s\n' "$*"; }
sudo_run() { printf '    sudo: %s\n' "$*"; sudo "$@"; }

case "${TERMINAL_APP:-$(uname -s)}" in
  iterm2 | Darwin) APP=iterm2 ;;
  windows-terminal | MINGW* | MSYS* | CYGWIN*) APP=windows-terminal ;;
  *) echo "install.sh sets up macOS (iTerm2) or Git Bash on Windows (Windows Terminal), not ${TERMINAL_APP:-$(uname -s)}" >&2; exit 2 ;;
esac
export TERMINAL_APP="$APP"   # ./sync.sh push follows the same branch

if [[ "$APP" == iterm2 ]]; then
  step "Homebrew packages"
  for f in bash starship bash-completion@2; do
    brew list --formula "$f" >/dev/null 2>&1 || brew install "$f"
  done
  for c in font-share-tech-mono font-jetbrains-mono-nerd-font; do
    brew list --cask "$c" >/dev/null 2>&1 || brew install --cask "$c"
  done
fi

if [[ "$APP" == windows-terminal ]]; then
  step "Native symbolic links (Developer Mode)"
  export MSYS=winsymlinks:nativestrict   # Git Bash's ln -s copies by default; nativestrict links or fails
  probe="$(mktemp -d)"
  : >"$probe/target"
  if ln -s "$probe/target" "$probe/link" 2>/dev/null && [[ -L "$probe/link" ]]; then
    rm -rf "$probe"
    echo "    ok"
  else
    rm -rf "$probe"
    echo "    install.sh cannot make native symbolic links, and it makes no copies in their place." >&2
    echo "    Turn on Developer Mode (Settings > System > For developers), then run ./install.sh again." >&2
    exit 1
  fi
fi

step "Symlinks"
link() {
  local target="$1" link="$2"
  if [[ -L "$link" && "$(readlink "$link")" == "$target" ]]; then
    echo "    ok $link"; return
  fi
  if [[ -L "$link" && "$(readlink "$link")" == "$ROOT/"* ]]; then
    rm "$link"   # an old link into this folder (moved file): repair it, no backup needed
  elif [[ -e "$link" || -L "$link" ]]; then
    mv "$link" "$link.pre-terminal"
    echo "    moved old $link to $link.pre-terminal"
  fi
  mkdir -p "$(dirname "$link")"
  ln -s "$target" "$link"
  echo "    linked $link -> $target"
}
link "$ROOT/bash/bash_profile" "$HOME/.bash_profile"
link "$ROOT/bash/bashrc" "$HOME/.bashrc"
link "$ROOT/themes/phosphor/starship.toml" "$HOME/.config/starship.toml"   # PHOSPHOR prompt (default profile); bash/bashrc picks each theme's config
link "$ROOT/claude-code/terminal.json" "$HOME/.claude/themes/terminal.json"   # Claude Code theme; select it once with /theme
if [[ "$APP" == iterm2 ]]; then
  link "$ROOT/auto-swatches/hex_sgr.py" "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py"
fi

step "Git hooks (commit message and shebang checks)"
source "$ROOT/tools/githooks.sh"   # hooks_path_set
if hooks_path_set "$ROOT"; then
  echo "    ok core.hooksPath is $(git -C "$ROOT" config core.hooksPath)"
else
  git -C "$ROOT" config core.hooksPath githooks
  echo "    set core.hooksPath to githooks"
fi

if [[ "$APP" == windows-terminal ]]; then
  # Git Bash gives LOCALAPPDATA and WINDIR as Windows paths; cygpath converts both ways.
  unix_path() { if command -v cygpath >/dev/null; then cygpath -u "$1"; else printf '%s\n' "$1"; fi; }
  win_path() { if command -v cygpath >/dev/null; then cygpath -w "$1"; else printf '%s\n' "$1"; fi; }
  reg_fonts() { MSYS2_ARG_CONV_EXCL='*' reg "$1" 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts' "${@:2}"; }

  step "Starship"
  if command -v starship >/dev/null || [[ -x "$(unix_path "${PROGRAMFILES:-C:/Program Files}")/starship/bin/starship.exe" ]]; then
    echo "    ok Starship"
  else
    winget install --id Starship.Starship --exact --source winget --accept-package-agreements --accept-source-agreements
    echo "    added Starship; open a new Git Bash window to use it"
  fi

  step "Fonts"
  USER_FONTS="$(unix_path "${LOCALAPPDATA:-$HOME/AppData/Local}")/Microsoft/Windows/Fonts"
  SYSTEM_FONTS="$(unix_path "${WINDIR:-C:/Windows}")/Fonts"
  font=ShareTechMono-Regular.ttf
  if [[ -f "$SYSTEM_FONTS/$font" ]] ||
    { [[ -f "$USER_FONTS/$font" ]] && reg_fonts query /v "Share Tech Mono (TrueType)" >/dev/null 2>&1; }; then
    echo "    ok Share Tech Mono"
  else
    mkdir -p "$USER_FONTS"
    cp "$ROOT/windows-terminal/fonts/$font" "$USER_FONTS/$font"
    reg_fonts add /v "Share Tech Mono (TrueType)" /t REG_SZ /d "$(win_path "$USER_FONTS/$font")" /f >/dev/null
    if powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
      -File "$(win_path "$ROOT/windows-terminal/load-font.ps1")" "$(win_path "$USER_FONTS/$font")"; then
      echo "    added Share Tech Mono for this user; restart Windows Terminal to use it"
    else
      echo "    added Share Tech Mono for this user; sign out and back in to use it"
    fi
  fi
  font=JetBrainsMonoNerdFontMono-Regular.ttf
  if [[ -f "$SYSTEM_FONTS/$font" || -f "$USER_FONTS/$font" ]]; then
    echo "    ok JetBrains Mono Nerd Font Mono"
  else
    echo "    MISSING  JetBrains Mono Nerd Font Mono (prompt icons); install it with: winget install DEVCOM.JetBrainsMonoNerdFont"
  fi

  step "Windows Terminal profiles and global settings"
  for theme in "$ROOT"/themes/*/; do
    "$ROOT/sync.sh" push "$(basename "$theme")"
  done
  source "$ROOT/tools/python.sh"   # python3 where only python or py exists; LF output on Windows
  source "$ROOT/windows-terminal/sync.sh"   # wt_tool: windows-terminal/build.py on that python3
  indent() { sed 's/^/    /'; }
  # Set once: a later Settings edit to them wins, as ./sync.sh never touches global settings.
  globals_set="$(git -C "$ROOT" rev-parse --absolute-git-dir)/windows-terminal-globals-set"
  if [[ -f "$globals_set" ]]; then
    echo "    ok global settings were set once ($(cat "$globals_set")); Settings edits to them stay"
  else
    wt_tool global defaultProfile "$PHOSPHOR_WT_GUID" | indent   # default profile: new windows open in PHOSPHOR
    wt_tool global theme system | indent   # window chrome follows Windows' light or dark mode
    date +%Y-%m-%d >"$globals_set"
  fi
else
  step "iTerm2 shell integration for bash"
  if [[ -f "$HOME/.iterm2_shell_integration.bash" ]]; then
    echo "    ok"
  else
    curl -fsSL https://iterm2.com/shell_integration/bash -o "$HOME/.iterm2_shell_integration.bash"
  fi

  step "Login shell: Bash 5"
  if grep -qx "$BASH5" /etc/shells; then
    echo "    ok /etc/shells"
  else
    echo "$BASH5" | sudo_run tee -a /etc/shells >/dev/null
  fi
  if [[ "$(dscl . -read "$HOME" UserShell | awk '{print $2}')" == "$BASH5" ]]; then
    echo "    ok login shell"
  else
    chsh -s "$BASH5"
  fi

  step "launchd PATH for GUI apps (takes effect after reboot)"
  if [[ "$(launchctl getenv PATH 2>/dev/null)" == "$LAUNCHD_PATH" ]]; then
    echo "    ok"
  else
    sudo_run launchctl config user path "$LAUNCHD_PATH"
  fi

  step "iTerm2 profiles and global settings"
  for theme in "$ROOT"/themes/*/; do
    "$ROOT/sync.sh" push "$(basename "$theme")"
  done
  defaults write com.googlecode.iterm2 "Default Bookmark Guid" -string "$PHOSPHOR_GUID"   # default profile: new windows open in PHOSPHOR
  defaults write com.googlecode.iterm2 TabStyleWithAutomaticOption -int 4   # Automatic theme: chrome follows macOS appearance
  defaults write com.googlecode.iterm2 TerminalMargin -int 14
  defaults write com.googlecode.iterm2 TerminalVMargin -int 10
  echo "    done; quit and reopen iTerm2 to apply theme and margins"

  step "Auto-swatches need iTerm2's Python runtime"
  if [[ -x "$HOME/Library/Application Support/iTerm2/uv/bin/uv" ]]; then
    echo "    ok"
  else
    echo "    install it in iTerm2: Scripts > Manage > Install Python Runtime, then restart iTerm2"
    echo "    until then, set the eight Auto-swatches triggers to \"disabled\": true in auto-swatches/triggers.json and push each theme"
  fi
fi

step "Done. Check with: ./sync.sh status, then python3 tools/contrast.py THEME for each theme"
