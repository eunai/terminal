#!/usr/bin/env bash
# The repo has no installer: docs/manual-setup.md gives the setup steps by hand. No tool or current
# document names the installer as a command. The records keep their text as history: research, the
# decisions log, and the released sections of the changelog; in the Unreleased section only the
# Removed entries may name it. This file names those terms, so the check skips it.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

INSTALLER_TERMS='install\.sh|terminal-themes install|install\.py|run_install|install_stand_ins'

test_no_tool_or_current_document_names_the_installer() {
  local hits
  hits="$(git -C "$REAL_ROOT" grep -nIE "$INSTALLER_TERMS" -- . \
    ':!docs/research/' ':!docs/decisions.md' ':!CHANGELOG.md' ':!tests/manual-setup.test.sh')"
  assert_eq "$hits" "" "installer named outside the records"
  # The Unreleased section, outside its Removed entries.
  hits="$(sed -n '/^## \[Unreleased\]/,/^## \[[0-9]/p' "$REAL_ROOT/CHANGELOG.md" \
    | awk '/^### /{section=$0} section != "### Removed"' | grep -nE "$INSTALLER_TERMS")"
  assert_eq "$hits" "" "installer named in the Unreleased section of CHANGELOG.md outside Removed"
  [[ ! -e "$REAL_ROOT/install.sh" ]] || fail "install.sh is still in the repo"
}

test_the_guide_and_the_list_of_changed_settings_exist() {
  [[ -f "$REAL_ROOT/docs/manual-setup.md" ]] || fail "docs/manual-setup.md is missing"
  [[ -f "$REAL_ROOT/docs/changed-settings.md" ]] || fail "docs/changed-settings.md is missing"
}

run_tests
