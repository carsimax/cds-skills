#!/usr/bin/env bash
# Deterministic tests for plugins/cds/bin/cds-diffstat on temp repos. No network.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
D="$ROOT/plugins/cds/bin/cds-diffstat"
S="$(mktemp -d)"; trap 'rm -rf "$S"' EXIT
FAILS=0
fail() { echo "FAIL: $*" >&2; FAILS=$((FAILS+1)); }
git_() { git -C "$R" -c user.email=t@t -c user.name=t "$@"; }
lines() { local i; for ((i=1;i<=$2;i++)); do echo "l$i"; done > "$1"; }

R="$S/repo"; git init -q -b main "$R"
mkdir -p "$R/src" "$R/tests" "$R/docs"
lines "$R/src/app.py" 5; lines "$R/src/old.py" 4; lines "$R/README.md" 1
git_ add -A; git_ commit -q -m base
git_ checkout -q -b feature
lines "$R/src/app.py" 8                      # code +3 (committed)
lines "$R/tests/a_test.py" 2                 # tests +2 (committed)
printf '\0\1\2' > "$R/blob.bin"              # binary (committed, skipped)
git_ add -A; git_ commit -q -m c1
MID="$(git_ rev-parse --short HEAD)"
lines "$R/src/new.py" 4; git_ add src/new.py # code +4 (staged)
git_ rm -q src/old.py                        # code +4 (deletion)
lines "$R/README.md" 3                       # docs +2 (unstaged)
lines "$R/docs/guide.md" 3                   # docs +3 (untracked)
lines "$R/src/u.py" 2                        # code +2 (untracked)
lines "$R/src/x.test.js" 1                   # tests +1 (untracked)
printf '\0\1' > "$R/untracked.bin"           # binary untracked, skipped
printf 'skip.log\nignored\n' > "$R/.gitignore" # code +2 (untracked, no extension)
printf 'junk\n' > "$R/skip.log"

[ -x "$D" ] || fail "cds-diffstat missing or not executable"

run() { (cd "$R" && "$D" "$@" 2>"$S/err"); }
out="$(run 2>&1)"; rc=$?
[ "$rc" = 0 ] || fail "default run exit $rc"
printf '%s\n' "$out" | grep -qE '^base: main \([0-9a-f]+\)$' || fail "base line: $out"
for kv in "code: 15" "tests: 3" "docs: 5" "budget: 15/400 ok"; do
  printf '%s\n' "$out" | grep -qxF "$kv" || fail "missing [$kv] in: $out"
done
out="$(run main 14)"; printf '%s\n' "$out" | grep -qxF "budget: 15/14 over" || fail "over line: $out"
[ "$(cd "$R" && "$D" main 15 >/dev/null; echo $?)" = 0 ] || fail "over/ok must exit 0"
out="$(run main 15)"; printf '%s\n' "$out" | grep -qxF "budget: 15/15 ok" || fail "at-limit line: $out"

# explicit base: only changes after the first feature commit 
out="$(run "$MID")"
printf '%s\n' "$out" | grep -qE "^base: $MID \\(" || fail "explicit base line: $out"
for kv in "code: 12" "tests: 1" "docs: 5"; do
  printf '%s\n' "$out" | grep -qxF "$kv" || fail "explicit base missing [$kv] in: $out"
done

# help
(cd "$R" && "$D" --help) | grep -qi usage || fail "--help lacks usage"

# no base resolves: repo whose only branch is "trunk"
T="$S/trunk"; git init -q -b trunk "$T"; git -C "$T" -c user.email=t@t -c user.name=t commit -q --allow-empty -m i
(cd "$T" && "$D" >"$S/o" 2>"$S/e"); rc=$?
{ [ "$rc" = 1 ] && [ -s "$S/e" ]; } || fail "unresolvable base: exit $rc"

# not a git repo
N="$S/plain"; mkdir "$N"
(cd "$N" && "$D" >"$S/o" 2>"$S/e"); rc=$?
{ [ "$rc" = 1 ] && [ -s "$S/e" ]; } || fail "non-repo: exit $rc"

[ "$FAILS" = 0 ] && echo "PASS: diffstat tests" || { echo "$FAILS failure(s)" >&2; exit 1; }
