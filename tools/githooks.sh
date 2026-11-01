# hooks_path_set ROOT: true when the repo at ROOT has core.hooksPath pointing at ROOT/githooks, as
# install.sh sets it ("githooks") or as worktree tools do (an absolute path to the same folder).
# Sourced by ./sync.sh and install.sh.
hooks_path_set() {
  local root="$1" value
  value="$(git -C "$root" config --path core.hooksPath 2>/dev/null)" || return 1
  if command -v cygpath >/dev/null; then value="$(cygpath -u "$value")"; fi   # Git Bash: C:/... -> /c/...
  [[ "$value" == /* ]] || value="$root/$value"   # git reads a relative path from the work tree's top
  [[ -d "$value" && "$(cd "$value" && pwd -P)" == "$(cd "$root/githooks" && pwd -P)" ]]
}
