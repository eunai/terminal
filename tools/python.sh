# python3 for the Bash scripts that run the Python tools. Sourced by ./sync.sh and tests/lib.sh.
# Leaves python3 alone where it runs Python 3, and otherwise defines it as a function:
#  - python3 missing or not Python 3 (python.org's Windows installer gives python and py, and
#    Windows may find the Microsoft Store stub, which exits 9009): the first of python, py -3 that is;
#  - Windows: Python ends lines with CRLF on stdout, so the function drops the CR and
#    $(python3 ...) gets the same text as on macOS.

_python=()
for _candidate in python3 python "py -3"; do
  # shellcheck disable=SC2086  # "py -3" is a command and its argument
  if command $_candidate -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then
    read -ra _python <<<"$_candidate"
    break
  fi
done
unset _candidate
if [[ ${#_python[@]} -eq 0 ]]; then
  echo "Python 3 not found: tried python3, python and py -3" >&2
  return 1
fi

case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    python3() { command "${_python[@]}" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; } ;;
  *)
    if [[ "${_python[0]}" != python3 ]]; then python3() { command "${_python[@]}" "$@"; }; fi ;;
esac
