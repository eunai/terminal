#!/usr/bin/env bash
# Run the whole suite: tests/run.sh   (one file: tests/sync.test.sh; one test: ONLY=pull tests/sync.test.sh)
# Needs Bash 5, Python 3 and starship. Works on temporary copies; never touches the real iTerm2 profiles.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
failed=0
for f in ./*.test.sh; do
  echo "== ${f#./}"
  bash "$f" || failed=1
done
if [[ $failed -eq 0 ]]; then echo "all suites passed"; else echo "SOME TESTS FAILED"; fi
exit $failed
