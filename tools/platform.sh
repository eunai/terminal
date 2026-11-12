# The checks ./sync.sh and install.sh run first, before anything changes. Sourced by both.
#   require_macos   stop with the usage-error status (2) unless this is macOS. The platform comes
#                   from uname, which the tests replace with a stand-in to reach the refusal on a Mac.
#   require_uv      stop with the usage-error status (2) when uv, which runs the tool, is missing.
require_macos() {
  local platform; platform="$(uname -s)"
  [[ "$platform" == Darwin ]] && return
  echo "This setup is for macOS with iTerm2, not $platform. v1.0.1 is the last version with Windows support." >&2
  exit 2
}

require_uv() {
  command -v uv >/dev/null 2>&1 && return
  echo "terminal-themes runs through uv, which is not installed (not on PATH)." >&2
  echo "Run ./install.sh: it installs uv with Homebrew." >&2
  exit 2
}
