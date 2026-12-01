#!/usr/bin/env bash
# Deterministic tests for hooks/report-check.sh (SubagentStop report shape). No model calls.
# Every case runs with jq and python3 (normal PATH) and without both (NOJQ PATH).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RC="$ROOT/plugins/cds/hooks/report-check.sh"
S="$(mktemp -d)"; trap 'rm -rf "$S"' EXIT
FAILS=0
fail() { echo "FAIL: $*" >&2; FAILS=$((FAILS+1)); }

# No-jq, no-python PATH: only the tools the script may rely on.
NOJQ="$S/nojq"; mkdir "$NOJQ"
for t in bash sed tr cat ls awk grep head dirname pwd env mktemp wc; do
  p="$(command -v "$t" 2>/dev/null)" && [ -x "$p" ] && ln -s "$p" "$NOJQ/$t"
done

# enc <text>: JSON string body (escapes backslash, quote, newline).
enc() { printf '%s' "$1" | awk 'BEGIN{ORS=""} {gsub(/\\/,"\\\\"); gsub(/"/,"\\\""); if (NR>1) print "\\n"; print}'; }
payload() { # message active(true|false)
  printf '{"session_id":"s","hook_event_name":"SubagentStop","stop_hook_active":%s,"agent_type":"cds:x","last_assistant_message":"%s","transcript_path":"/t"}' "${2:-false}" "$(enc "$1")"
}

# check <agent> <allow|deny> <message> [needle in stderr] [active]
check() {
  local agent="$1" want="$2" msg="$3" needle="${4:-}" active="${5:-false}" j rc p
  for j in 1 0; do
    [ "$j" = 1 ] && ! command -v jq >/dev/null 2>&1 && continue
    p="$PATH"; [ "$j" = 0 ] && p="$NOJQ"
    payload "$msg" "$active" | PATH="$p" "$RC" "$agent" >"$S/out" 2>"$S/err"; rc=$?
    if [ "$want" = deny ]; then
      [ "$rc" = 2 ] || { fail "[jq=$j] $agent expected deny (exit 2) got $rc: $msg"; continue; }
      [ "$(wc -l <"$S/err" | tr -d ' ')" = 1 ] && [ ! -s "$S/out" ] || fail "[jq=$j] $agent deny needs one-line stderr, no stdout: $msg"
      [ -z "$needle" ] || grep -qi -- "$needle" "$S/err" || fail "[jq=$j] $agent stderr lacks '$needle': $(cat "$S/err")"
    else
      [ "$rc" = 0 ] && [ ! -s "$S/out" ] || fail "[jq=$j] $agent expected silent allow got $rc: $msg"
    fi
  done
}

# ---- builder ----
B=builder
check $B allow $'status: completed\nsummary: did x (R1)\nfiles_changed: a: b\nchecks:\n- `bash t.sh`: PASS 3 tests\nrisks: none'
check $B allow $'**status:** partial\n**checks:**\n- `bash -c "echo hi"`: exit 0, printed "hi"\n- `bash t2.sh`: 1 failing (see output)'
check $B allow $'status: blocked\nsummary: cannot proceed\nrisks: none'
check $B allow $'status: needs_decision\nquestion: which path?'
check $B allow $'status: completed\nsummary: docs only\nchecks: none; no checks were assigned'
check $B allow $'status: completed\nchecks:\n- `bash t.sh`: not run: no jq on this host'
check $B allow $'status: completed\nsummary: docs\nchecks: none assigned\nrisks: none'
check $B allow $'status: completed\nsummary: docs\nchecks: n/a, the brief listed no checks\nrisks: none'
check $B allow $'status: completed\nchecks: none (no checks assigned)'
check $B allow $'status: completed\nchecks:\n- `bash -c \'echo a: b\'`: a: b printed, exit 0'
check $B deny  $'status: completed\nsummary: docs\nchecks: none\nrisks: none' "checks"
check $B deny  $'status: completed\nsummary: docs\nchecks: n/a' "checks"
check $B deny  $'status: completed\nsummary: docs only\nrisks: none' "checks"
check $B deny  $'status: partial\nchecks: none assigned' "checks"
check $B deny  $'summary: x\nchecks:\n- `bash t.sh`: PASS' "status"
check $B deny  $'status: done\nchecks:\n- `bash t.sh`: PASS' "status"
check $B deny  $'status: completed\nsummary: x' "checks"
check $B deny  $'status: partial\nsummary: x\nrisks: none' "checks"
check $B deny  $'status: completed\nchecks:\n- `bash t.sh`: should pass' "result"
check $B deny  $'status: completed\nchecks:\n- `bash t.sh`: not run' "result"
check $B deny  $'status: completed\nchecks:\n- `bash t.sh`:' "result"
check $B deny  $'status: completed\nchecks:\n- `bash a.sh`: PASS\n- `bash b.sh`: should pass' "result"
check $B allow 'Report handed back separately.'
check $B allow $'status: completed\nsummary: x' "" true
check $B allow $'status: completed\nchecks:\n- `bash t.sh`: should pass' "" true

# ---- checker ----
C=checker
check $C allow $'R1: met - `bash t.sh`: ok, 4 passed\nR2: unmet - plugins/a.sh:12 returns 0 on empty input\nR3: unverified - no runner available\nblockers: R2\nscratch: none'
check $C allow $'R1: met\n  evidence: `bash t.sh` printed PASS'
check $C allow $'**R1:** met: path/to/f.sh:3 shows the check'
check $C deny  $'R1: met - `bash t.sh`: ok\nR2: unmet' "evidence"
check $C deny  $'R1: met\nR2: unverified' "evidence"
check $C allow 'Verdicts are in the report I handed back.'
check $C allow $'R1: met' "" true

# ---- reviewer ----
R=reviewer
J='{"lens":"risk","rows":[{"id":"risk-1","location":"a.sh:1","severity":"note","claim":"c","evidence":"e"}],"summary":"reviewed a.sh"}'
check $R allow "$J"
check $R allow $'```json\n{\n  "lens": "risk",\n  "rows": [],\n  "summary": "nothing found"\n}\n```'
check $R allow $'Here is my review:\n{"lens":"reliability","rows":[],"summary":"ok"}\nDone.'
check $R deny  '{"lens":"risk","rows":[]}' "summary"
check $R deny  '{"rows":[],"summary":"s"}' "lens"
check $R deny  '{"lens":"risk","summary":"s"}' "rows"
check $R deny  '{"lens":"risk","rows":[,"summary":"s"' "JSON"
check $R deny  $'```json\n{"lens":"risk","rows":[{"id":"x"],"summary":"s"}\n```' "JSON"
check $R allow 'Review handed back separately.'
check $R allow '{"lens":"risk","rows":[' "" true

# Bad usage: unknown agent mode fails closed with exit 2 and one-line stderr.
printf '{}' | "$RC" nope >"$S/out" 2>"$S/err"; rc=$?
[ "$rc" = 2 ] && [ "$(wc -l <"$S/err" | tr -d ' ')" = 1 ] || fail "unknown mode: expected exit 2 + one-line stderr, got $rc"

[ "$FAILS" = 0 ] || { echo "$FAILS report test(s) failed" >&2; exit 1; }
echo "PASS: report tests"
