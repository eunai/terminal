#!/usr/bin/env bash
# A fresh clone of the repo, as Git for Windows makes it (core.autocrlf=true), keeps LF line ends.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

test_a_clone_with_autocrlf_keeps_lf_in_scripts_json_and_prompts() {
  sandbox
  local clone="$TMP_BASE/clone.$RANDOM"
  git -c core.autocrlf=true clone -q "$ROOT" "$clone" || fail "clone failed"
  local f crlf=()
  while IFS= read -r f; do
    if grep -q $'\r' "$clone/$f"; then crlf+=("$f"); fi
  done < <(git -C "$clone" ls-files '*.sh' '*.json' '*.toml' '*.py' 'bash/*' 'githooks/*')
  assert_eq "${crlf[*]}" "" "files checked out with CRLF"
  assert_contains "$(git -C "$clone" ls-files 'bash/*' 'githooks/*')" "githooks/pre-commit" "extensionless scripts are checked"
}

run_tests
