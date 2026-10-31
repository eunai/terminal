#!/usr/bin/env bash
# The git hooks in githooks/: commit-msg (commit message rules) and pre-commit (script shebangs).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# try_commit FILE CONTENT MESSAGE: stage FILE in the sandbox repo and commit it through the hooks.
try_commit() {
  printf '%s\n' "$2" >"$ROOT/$1"
  git -C "$ROOT" add "$1"
  git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid -c core.hooksPath=githooks \
    commit -q -m "$3" 2>&1
}

test_commit_msg_accepts_a_plain_conventional_commit() {
  sandbox
  local out; out="$(try_commit note.txt hi 'docs: add a note')"
  assert_status $? 0 "plain commit: $out"
}

test_commit_msg_accepts_a_scope_and_a_body() {
  sandbox
  local out; out="$(try_commit note.txt hi $'fix(sync): keep the theme\n\nThe body explains why.')"
  assert_status $? 0 "scoped commit: $out"
}

test_commit_msg_rejects_a_co_authored_by_trailer() {
  sandbox
  local out; out="$(try_commit note.txt hi $'docs: add a note\n\nCo-Authored-By: Someone <x@example.invalid>')"
  assert_status $? 1 "co-author trailer"
  assert_contains "$out" "AI attribution" "reason"
}

test_commit_msg_rejects_a_generated_with_line() {
  sandbox
  local out; out="$(try_commit note.txt hi $'docs: add a note\n\nGenerated with [Claude Code](https://claude.com/claude-code)')"
  assert_status $? 1 "generated-with line"
}

test_commit_msg_rejects_a_subject_that_is_not_conventional() {
  sandbox
  local out; out="$(try_commit note.txt hi 'Add a note')"
  assert_status $? 1 "plain subject"
  assert_contains "$out" "Conventional Commits" "reason"
}

test_pre_commit_rejects_a_bin_bash_shebang() {
  sandbox
  local out; out="$(try_commit run.sh $'#!/bin/bash\necho hi' 'chore: add a script')"
  assert_status $? 1 "bin/bash shebang"
  assert_contains "$out" "run.sh" "names the file"
}

test_pre_commit_accepts_an_env_bash_shebang() {
  sandbox
  local out; out="$(try_commit run.sh $'#!/usr/bin/env bash\necho hi' 'chore: add a script')"
  assert_status $? 0 "env bash shebang: $out"
}

test_pre_commit_accepts_a_binary_file_without_warnings() {
  sandbox
  printf '\xff\xd8\0JFIF\n' >"$ROOT/image.jpg"   # a NUL byte on the first line, as in a JPEG
  git -C "$ROOT" add image.jpg
  local out; out="$(git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid -c core.hooksPath=githooks \
    commit -q -m 'docs: add an image' 2>&1)"
  assert_status $? 0 "binary commit: $out"
  assert_eq "$out" "" "hook output"
}

run_tests
