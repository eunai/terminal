#!/usr/bin/env bash
# Run the whole suite: tests/run.sh   (one file: tests/sync.test.sh; one test: ONLY=pull tests/sync.test.sh)
# SHARD=k/N runs shard k of N: test files go, longest first, to the shard with the fewest lines so far,
# so every file lands in exactly one shard. CI splits the slow Windows run this way.
# Needs Bash 5, Python 3 and starship. Works on temporary copies; never touches the real iTerm2 profiles.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
files=(./*.test.sh)
if [[ -n "${SHARD:-}" ]]; then
  if ! [[ "$SHARD" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] || ((BASH_REMATCH[1] > BASH_REMATCH[2])); then
    echo "SHARD must be k/N with 1 <= k <= N, not [$SHARD]" >&2
    exit 2
  fi
  k=${BASH_REMATCH[1]} n=${BASH_REMATCH[2]}
  load=() files=()
  for ((i = 1; i <= n; i++)); do load[i]=0; done
  while read -r lines f; do
    best=1
    for ((i = 2; i <= n; i++)); do ((load[i] < load[best])) && best=$i; done
    load[best]=$((load[best] + lines))
    [[ $best -eq $k ]] && files+=("$f")
  done < <(wc -l ./*.test.sh | grep -v ' total$' | LC_ALL=C sort -k1,1nr -k2,2)
  echo "shard $SHARD: ${files[*]#./}"
fi
failed=0
for f in "${files[@]}"; do
  echo "== ${f#./}"
  bash "$f" || failed=1
done
if [[ $failed -eq 0 ]]; then echo "all suites passed"; else echo "SOME TESTS FAILED"; fi
exit $failed
