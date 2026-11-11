# require_macos: stop with the usage-error status (2) unless this is macOS, before anything changes.
# Sourced by ./sync.sh and install.sh, which call it first. The platform comes from uname, which the
# tests replace with a stand-in to reach the refusal on a Mac.
require_macos() {
  local platform; platform="$(uname -s)"
  [[ "$platform" == Darwin ]] && return
  echo "This setup is for macOS with iTerm2, not $platform. v1.0.1 is the last version with Windows support." >&2
  exit 2
}
