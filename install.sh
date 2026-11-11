#!/usr/bin/env bash
# Bootstrap the screen terminal themes and shell environment on a Mac with iTerm2, from Terminal.
# Safe to re-run: each step checks first. Steps that need sudo are printed before they run.
# macOS only: on another platform it stops before it changes anything.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/tools/platform.sh"   # require_macos
require_macos
BASH5=/opt/homebrew/bin/bash
SPRITE_GUID=5B21D0C0-0221-4A11-9E00-07AC0D000221   # iterm2/sprite/profile.json; picked per window
NODE_GUID=986EFFD6-46A2-4E2A-A4B8-7548F4127980     # iterm2/node/profile.json; picked per window
PHOSPHOR_GUID=66417556-39F6-45DE-AB0B-B4DB2A94DB55 # iterm2/phosphor/profile.json; the default profile
SURAMAR_GUID=CF03E61F-AD82-49EF-B2C5-F8581BEBD05F  # iterm2/suramar/profile.json; picked per window
LAUNCHD_PATH=/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

step() { printf '\n==> %s\n' "$*"; }
sudo_run() { printf '    sudo: %s\n' "$*"; sudo "$@"; }

step "Homebrew packages"
for f in bash starship bash-completion@2; do
  brew list --formula "$f" >/dev/null 2>&1 || brew install "$f"
done
for c in font-share-tech-mono font-jetbrains-mono-nerd-font; do
  brew list --cask "$c" >/dev/null 2>&1 || brew install --cask "$c"
done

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
link "$ROOT/auto-swatches/hex_sgr.py" "$HOME/Library/Application Support/iTerm2/Scripts/AutoLaunch/hex_sgr.py"

step "Git hooks (commit message and shebang checks)"
source "$ROOT/tools/githooks.sh"   # hooks_path_set
if hooks_path_set "$ROOT"; then
  echo "    ok core.hooksPath is $(git -C "$ROOT" config core.hooksPath)"
else
  git -C "$ROOT" config core.hooksPath githooks
  echo "    set core.hooksPath to githooks"
fi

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

step "Done. Check with: ./sync.sh status, then python3 tools/contrast.py THEME for each theme"
