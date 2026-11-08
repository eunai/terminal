#!/usr/bin/env bash
# The git hooks in githooks/: commit-msg (commit message rules) and pre-commit (script shebangs).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# commit_staged MESSAGE [GIT_OPTION...]: commit what is staged in the sandbox repo through the hooks.
commit_staged() {
  git -C "$ROOT" -c user.name=test -c user.email=test@example.invalid -c core.hooksPath=githooks \
    commit -q -m "$@" 2>&1
}

# try_commit FILE CONTENT MESSAGE: stage FILE in the sandbox repo and commit it through the hooks.
try_commit() {
  printf '%s\n' "$2" >"$ROOT/$1"
  git -C "$ROOT" add "$1"
  commit_staged "$3"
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
  assert_contains "$out" "is an attribution line" "reason"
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
  local out; out="$(commit_staged 'docs: add an image')"
  assert_status $? 0 "binary commit: $out"
  assert_eq "$out" "" "hook output"
}

# A NUL in the first line marks a binary; removing it must not turn the line into a shebang.
test_pre_commit_accepts_a_nul_before_a_bin_bash_shebang() {
  sandbox
  printf '#!\0/bin/bash\n' >"$ROOT/blob.bin"
  git -C "$ROOT" add blob.bin
  local out; out="$(commit_staged 'docs: add a blob')"
  assert_status $? 0 "NUL before /bin/bash: $out"
  assert_eq "$out" "" "hook output"
}

# A guard, not a regression test: earlier versions of the hook also accepted this (a986ff6 by
# deleting the NUL, 7f8dd99 by marking it as 0x01).
test_pre_commit_accepts_a_nul_inside_an_env_bash_shebang() {
  sandbox
  printf '#!/usr/bin/env ba\0sh\n' >"$ROOT/blob.bin"
  git -C "$ROOT" add blob.bin
  local out; out="$(commit_staged 'docs: add a blob')"
  assert_status $? 0 "NUL inside env bash: $out"
  assert_eq "$out" "" "hook output"
}

# The verdict rests on the whole first line, however long; only the quoted line is cut short.
test_pre_commit_rejects_bash_past_byte_256_of_the_first_line() {
  sandbox
  { printf '#!/usr/bin/env'; printf '%242s' ''; printf 'bash\n'; } >"$ROOT/run.sh"
  git -C "$ROOT" add run.sh
  local out; out="$(commit_staged 'chore: add a script')"
  assert_status $? 1 "bash after byte 256"
  assert_contains "$out" "run.sh starts with '#!/usr/bin/env  " "names the file"
  assert_contains "$out" "…'; use" "marks the cut"
}

test_pre_commit_accepts_a_nul_past_byte_256_of_the_first_line() {
  sandbox
  { printf '#!/bin/bash'; printf '%245s' '' | tr ' ' x; printf '\0\n'; } >"$ROOT/blob.bin"
  git -C "$ROOT" add blob.bin
  local out; out="$(commit_staged 'docs: add a blob')"
  assert_status $? 0 "NUL after byte 256: $out"
  assert_eq "$out" "" "hook output"
}

# A real 0x01 byte is not a NUL: env -S makes the rest of the line a comment, so this is a Bash script.
test_pre_commit_rejects_a_bash_shebang_holding_a_soh_byte() {
  sandbox
  printf '#!/usr/bin/env -S bash -e #\1\necho hi\n' >"$ROOT/run.sh"
  git -C "$ROOT" add run.sh
  local out; out="$(commit_staged 'chore: add a script')"
  assert_status $? 1 "SOH in shebang"
  assert_contains "$out" "run.sh starts with" "names the file"
}

# An 8 MiB first line without a newline yields a short message.
test_pre_commit_reports_a_long_first_line_in_a_short_message() {
  sandbox
  { printf '#!/bin/bash'; head -c 8388608 /dev/zero | tr '\0' x; } >"$ROOT/run.sh"
  git -C "$ROOT" add run.sh
  local out; out="$(commit_staged 'chore: add a script')"
  assert_status $? 1 "long /bin/bash line"
  assert_contains "$out" "run.sh starts with '#!/bin/bash" "names the file"
  (( ${#out} < 1024 )) || fail "message is ${#out} bytes long"
  assert_contains "$out" "…'; use" "marks the cut"
}

test_pre_commit_rejects_a_symlink_replaced_by_a_bin_bash_script() {
  sandbox
  ln -s note.txt "$ROOT/run.sh"
  git -C "$ROOT" add run.sh
  commit_staged 'chore: add a link' >/dev/null || fail "symlink commit"
  rm "$ROOT/run.sh"
  local out; out="$(try_commit run.sh $'#!/bin/bash\necho hi' 'chore: make the link a script')"
  assert_status $? 1 "symlink to script type change"
  assert_contains "$out" "run.sh" "names the file"
}

test_pre_commit_accepts_a_symlink_whose_target_reads_like_a_shebang() {
  sandbox
  ln -s '#!/bin/bash' "$ROOT/link"
  git -C "$ROOT" add link
  local out; out="$(commit_staged 'chore: add a link')"
  assert_status $? 0 "symlink target: $out"
  assert_eq "$out" "" "hook output"
}

test_pre_commit_rejects_a_renamed_bin_bash_script() {
  sandbox
  printf '#!/bin/bash\necho hi\n' >"$ROOT/old.sh"
  git -C "$ROOT" add old.sh
  commit_staged 'chore: add a script' --no-verify >/dev/null || fail "setup commit"
  git -C "$ROOT" mv old.sh new.sh
  local out; out="$(commit_staged 'chore: rename a script')"
  assert_status $? 1 "renamed /bin/bash script"
  assert_contains "$out" "pre-commit: new.sh starts with '#!/bin/bash'" "names the new path"
}

test_pre_commit_rejects_an_executable_bin_bash_script() {
  sandbox
  printf '#!/bin/bash\necho hi\n' >"$ROOT/run.sh"
  chmod +x "$ROOT/run.sh"
  git -C "$ROOT" add run.sh
  local out; out="$(commit_staged 'chore: add a script')"
  assert_status $? 1 "executable /bin/bash script"
}

# check_odd_name NAME: a /bin/bash script named NAME is rejected, and the message names it.
check_odd_name() {
  printf '#!/bin/bash\n' >"$ROOT/$1"
  git -C "$ROOT" add "$1"
  local out; out="$(commit_staged 'chore: add a script')"
  assert_status $? 1 "odd name [$1]"
  assert_contains "$out" "pre-commit: $1 starts with" "names the file"
}

test_pre_commit_checks_file_names_with_spaces() {
  sandbox
  check_odd_name 'my script.sh'
}

test_pre_commit_checks_file_names_with_newlines() {
  if on_windows; then skip "Windows file names cannot hold a newline"; fi
  sandbox
  check_odd_name $'two\nlines.sh'
}

run_tests
