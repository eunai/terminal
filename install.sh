#!/usr/bin/env bash
# Bootstrap the screen terminal themes and shell environment on a Mac with iTerm2, from Terminal.
# Runs on the Bash that macOS ships (3.2): it checks the platform and Homebrew, installs uv with
# Homebrew if it is missing, then hands over to the tool, terminal-themes install
# (src/terminal_themes/install.py), which does the install steps.
# Safe to re-run: each step checks first. Steps that need sudo are printed before they run.
# macOS only: on another platform it stops before it changes anything.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/tools/platform.sh"   # require_macos
require_macos
if ! command -v brew >/dev/null 2>&1; then
  echo "install.sh needs Homebrew, which is not installed (no brew on PATH)." >&2
  echo "Install it from https://brew.sh, then run ./install.sh again." >&2
  exit 2
fi
command -v uv >/dev/null 2>&1 || brew install uv
export TERMINAL_THEMES_ROOT="$ROOT"   # the folder as this shell spells it, for links and printed paths
exec uv run --frozen --project "$ROOT" terminal-themes install
