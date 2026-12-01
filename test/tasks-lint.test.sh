#!/usr/bin/env bash
# Deterministic tests for plugins/cds/bin/cds-tasks-lint on temp fixtures. No network.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
L="$ROOT/plugins/cds/bin/cds-tasks-lint"
S="$(mktemp -d)"; trap 'rm -rf "$S"' EXIT
FAILS=0
fail() { echo "FAIL: $*" >&2; FAILS=$((FAILS+1)); }

# run <args...> with stdin from $IN (default empty); sets RC, OUT (stdout), ERR (stderr)
run() { RC=0; "$L" "$@" <"${IN:-/dev/null}" >"$S/out" 2>"$S/err" || RC=$?; OUT="$(cat "$S/out")"; ERR="$(cat "$S/err")"; }
# expect <label> <rc> <pattern-in-output-or-empty>
expect() {
  [ "$RC" = "$2" ] || fail "$1: exit $RC, want $2 ($OUT$ERR)"
  if [ -n "$3" ]; then printf '%s\n%s' "$OUT" "$ERR" | grep -Eq -- "$3" || fail "$1: no match for /$3/ in: $OUT$ERR"; fi
}

mk() { # mk <file> <body...>
  mkdir -p "$(dirname "$1")"; shift_f="$1"; shift; printf '%s\n' "$@" > "$shift_f"
}
HDR=("Objective: x" "Branch: b")
mk "$S/clean.md" "${HDR[@]}" "## Requirements" "- R1 first" "- R2 second" "## Tasks" \
  "- T1 [pending] R1, R2 builder. done when: tests pass" "## Log" "- L1 request"
run "$S/clean.md"; expect clean 0 ""; [ -z "$OUT$ERR" ] || fail "clean: output not empty"

# list-less lines and R-list forms are tolerated
mk "$S/loose.md" "## Requirements" "R1 a" "R2 b" "## Tasks" "T1 R1,R2 builder. Done When: ok" "## Log" "L1 req"
run "$S/loose.md"; expect loose 0 ""

mk "$S/order.md" "## Requirements" "- R1 a" "## Log" "- L1 x" "## Tasks" "- T1 R1 done when: y"
run "$S/order.md"; expect order 1 "order.md:[0-9]+: .*order"

mk "$S/nosec.md" "## Requirements" "- R1 a" "## Tasks" "- T1 R1 done when: y"
run "$S/nosec.md"; expect missing-section 1 "nosec.md:[0-9]+: .*## Log"

mk "$S/uncov.md" "## Requirements" "- R1 a" "- R2 b" "## Tasks" "- T1 R1 done when: y" "## Log" "- L1 x"
run "$S/uncov.md"; expect uncovered 1 "uncov.md:3: .*R2"

mk "$S/undef.md" "## Requirements" "- R1 a" "## Tasks" "- T1 R1,R9 done when: y" "- T2 builder done when: z" "## Log" "- L1 x"
run "$S/undef.md"; expect undefined 1 "undef.md:4: .*R9"; expect no-R 1 "undef.md:5: .*T2"

mk "$S/nodone.md" "## Requirements" "- R1 a" "## Tasks" "- T1 R1 builder" "## Log" "- L1 x"
run "$S/nodone.md"; expect nodone 1 "nodone.md:4: .*done when"

mk "$S/nol1.md" "## Requirements" "- R1 a" "## Tasks" "- T1 R1 done when: y" "## Log" "- L2 later"
run "$S/nol1.md"; expect nol1 1 "nol1.md:[0-9]+: .*L1"

# realistic file: header block, bold IDs, (R3), R1/R2 list, mixed-case Done when, L1 and L2
REAL=("# Feature: login" "Objective: add login" "Branch: feat/login" "Delivery: ask-on-risk" "Test: npm test" ""
  "## Requirements" "" "- **R1** \"users sign in\"" "- **R2** \"errors are shown\"" "- **R3** \"sessions expire\"" ""
  "## Tasks" "" "- **T1** [pending] R1/R2 route: builder. Done when: login test passes"
  "- **T2** [pending] route: builder (R3). Done when: expiry test passes" ""
  "## Log" "" "- **L1** add login" "- **L2** also expire sessions")
mk "$S/real.md" "${REAL[@]}"
run "$S/real.md"; expect real-file 0 ""; [ -z "$OUT$ERR" ] || fail "real-file: output not empty"
mk "$S/rp/.cds/tasks/real.md" "${REAL[@]}"
RC=0; (cd "$S/rp" && "$L" >"$S/out" 2>&1) || RC=$?; [ "$RC" = 0 ] && [ ! -s "$S/out" ] || fail "real-scan: rc=$RC $(cat "$S/out")"

# multiple files: problems from the bad one only, exit 1; clean ones stay silent
run "$S/clean.md" "$S/uncov.md"; expect multi 1 "uncov.md:3:"; printf '%s' "$OUT" | grep -q clean.md && fail "multi: clean file reported"

# no args: lint .cds/tasks/*.md under cwd
E="$S/empty"; mkdir -p "$E"; RC=0; (cd "$E" && "$L" >/dev/null 2>&1) || RC=$?; [ "$RC" = 0 ] || fail "no files: exit $RC"
P="$S/proj"; mk "$P/.cds/tasks/f.md" "## Requirements" "- R1 a" "## Tasks" "- T1 done when: y" "## Log" "- L1 x"
RC=0; (cd "$P" && "$L" >"$S/out" 2>&1) || RC=$?; [ "$RC" = 1 ] && grep -q '^\.cds/tasks/f.md:4:' "$S/out" || fail "no args: rc=$RC $(cat "$S/out")"

# --hook, with jq and without
NOJQ="$S/nojq"; mkdir -p "$NOJQ"
for t in awk sed cat grep bash env sort tr; do ln -s "$(command -v $t)" "$NOJQ/$t"; done
hook() { # hook <label> <rc> <pattern> <file_path> ; runs with jq (if present) and without
  local label="$1" rc="$2" pat="$3" fp="$4" mode
  printf '{"tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"x"}}' "$fp" > "$S/in"
  for mode in jq nojq; do
    [ "$mode" = jq ] && ! command -v jq >/dev/null 2>&1 && continue
    RC=0
    if [ "$mode" = jq ]; then "$L" --hook <"$S/in" >"$S/out" 2>"$S/err" || RC=$?
    else PATH="$NOJQ" "$NOJQ/bash" "$L" --hook <"$S/in" >"$S/out" 2>"$S/err" || RC=$?; fi
    OUT="$(cat "$S/out")"; ERR="$(cat "$S/err")"
    expect "$label/$mode" "$rc" "$pat"
    [ -z "$OUT" ] || fail "$label/$mode: stdout not empty"
    [ "$rc" = 0 ] && [ -n "$ERR" ] && fail "$label/$mode: stderr not empty"
  done
}
mkdir -p "$S/w/.cds/tasks"; cp "$S/uncov.md" "$S/w/.cds/tasks/bad.md"; cp "$S/clean.md" "$S/w/.cds/tasks/ok.md"
cp "$S/uncov.md" "$S/w/.cds/bad.md"; cp "$S/uncov.md" "$S/w/.cds/tasks/bad.txt"
hook inside-bad 2 "bad.md:3:" "$S/w/.cds/tasks/bad.md"
hook inside-ok 0 "" "$S/w/.cds/tasks/ok.md"
hook outside 0 "" "$S/w/.cds/bad.md"
hook non-md 0 "" "$S/w/.cds/tasks/bad.txt"
(cd "$S/w" && printf '{"tool_input":{"file_path":".cds/tasks/bad.md"}}' | "$L" --hook >/dev/null 2>"$S/err"); RC=$?
[ "$RC" = 2 ] && grep -q 'bad.md:3:' "$S/err" || fail "hook relative path: rc=$RC $(cat "$S/err")"

[ "$FAILS" = 0 ] && echo "tasks-lint tests passed" || { echo "$FAILS failure(s)" >&2; exit 1; }
