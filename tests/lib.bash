# Shared by the test files, loaded with `load lib`. Works in macOS's bash 3.2.
# shellcheck disable=SC2034 # the test files use it
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# An agent that runs the tests must not be seen by what they test.
unset CLAUDECODE

# Runs a command that must fail with a message holding $1.
fails_with() {
  local pattern="$1" out; shift
  if out="$("$@" 2>&1)"; then echo "passed: $*"; echo "$out"; return 1; fi
  grep -qF -- "$pattern" <<< "$out" || { echo "$out"; return 1; }
}
