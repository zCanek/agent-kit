#!/usr/bin/env bash
# Shared helpers for kit tests. Source it; do not run it.
# check <name> <expected_exit> <actual_exit> [<expected_stdout> <actual_stdout>]
# fakebin <dir> <name> <script-body>   writes an executable stub <dir>/<name>
# finish                               exits 1 if any check failed
fails=0

check() {
  if [[ "$2" != "$3" ]]; then echo "FAIL $1: exit $3, want $2"; fails=$((fails + 1)); return 0; fi
  if [[ $# -ge 5 && "$4" != "$5" ]]; then echo "FAIL $1: stdout '$5', want '$4'"; fails=$((fails + 1)); return 0; fi
  echo "ok   $1"
}

fakebin() {
  mkdir -p "$1"
  printf '#!/usr/bin/env bash\n%s\n' "$3" > "$1/$2"
  chmod +x "$1/$2"
}

finish() {
  if [[ $fails -gt 0 ]]; then echo "$fails failed"; exit 1; fi
  exit 0
}
