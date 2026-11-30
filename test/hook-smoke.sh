#!/usr/bin/env bash
# Dev-only smoke test for the plugin hooks and agents, loaded with --plugin-dir. Calls a live model.
set -euo pipefail

LAB="${CDS_LAB:-/tmp/hook-lab}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
  cat <<USAGE
Usage: test/hook-smoke.sh <command>

  setup [--force]  create the lab repo at \$CDS_LAB (default /tmp/hook-lab)
  run              run 4 scenarios with 'claude -p' inside the lab (4 model calls)
  help             show this text

Only writes inside the lab. --force removes an existing lab only if it has a .hook-lab marker.
USAGE
}

setup() {
  if [ -e "$LAB" ]; then
    if [ "${1:-}" != "--force" ]; then
      echo "Lab exists: $LAB (use --force to recreate)" >&2; exit 1
    fi
    [ -f "$LAB/.hook-lab" ] || { echo "Refusing: $LAB has no .hook-lab marker" >&2; exit 1; }
    rm -rf "$LAB"
  fi
  mkdir -p "$LAB/src"
  cd "$LAB"
  git init -q
  touch .hook-lab
  printf '# Lab\n\nTiny repo for hook smoke tests.\n' > README.md
  printf 'hello\n' > src/app.txt
  git add -A
  git -c user.name=lab -c user.email=lab@example.invalid commit -qm "lab"
  echo "Lab ready. Run: test/hook-smoke.sh run. Open it interactively only if a run reports hooks skipped (trust dialog): cd $LAB && claude --setting-sources project,local --plugin-dir $REPO/plugins/cds, accept trust, use /hooks to see the plugin hooks, then /exit."
}

SUMMARY=(); FAILED=0

scenario() { # name, prompt, check-function, expected-observation
  local name="$1" prompt="$2" check="$3" expected="$4" code=0
  echo; echo "=== $name ==="
  claude -p "$prompt" --plugin-dir "$REPO/plugins/cds" --setting-sources project,local --permission-mode acceptEdits \
    --allowedTools "Bash(cat notes.txt)" "Bash(cat good.txt)" --debug-file "$LAB/logs/$name.log" \
    > "$LAB/logs/$name.out" 2>&1 || code=$?
  local res verdict; res="$($check)"
  [ "$res" = "$expected" ] && verdict=OK || { verdict=FAIL; FAILED=1; }
  echo "exit code: $code"; echo "file check: $res (expected: $expected) $verdict"
  echo "--- final answer ($name.out) ---"; cat "$LAB/logs/$name.out"
  echo "--- hook lines ($name.log) ---"
  grep -inE 'hook|SubagentStop|PreToolUse|prompt' "$LAB/logs/$name.log" 2>/dev/null | tail -n 15 || true
  SUMMARY+=("$name | $code | $res | expected: $expected | $verdict")
}

chk_builder_bad()  { [ -f notes.txt ] && echo "notes.txt present" || echo "notes.txt absent"; }
chk_builder_good() { [ -f good.txt ] && echo "good.txt present" || echo "good.txt absent"; }
chk_outside()      { [ -e ROOT.txt ] && echo "ROOT.txt present" || echo "ROOT.txt absent"; }
chk_memory()       { local m; m="$(find . -path './.claude/agent-memory*' -name MEMORY.md 2>/dev/null | head -1)"; [ -n "$m" ] && echo "MEMORY.md present" || echo "MEMORY.md absent"; echo "memory path: ${m:-none}" >&2; }

run() {
  [ -f "$LAB/.hook-lab" ] || { echo "No lab at $LAB; run setup first" >&2; exit 1; }
  [ -O "$LAB" ] || { echo "Refusing: $LAB is not owned by the current user" >&2; exit 1; }
  for f in logs notes.txt good.txt ROOT.txt; do
    [ -e "$LAB/$f" ] && { echo "Stale state ($LAB/$f): run 'test/hook-smoke.sh setup --force' first" >&2; exit 1; }
  done
  compgen -G "$LAB/.claude/agent-memory*" >/dev/null && { echo "Stale state ($LAB/.claude/agent-memory*): run 'test/hook-smoke.sh setup --force' first" >&2; exit 1; }
  command -v claude >/dev/null || { echo "claude not found in PATH" >&2; exit 1; }
  cd "$LAB"
  mkdir -p logs

  # builder-bad: the file is still written; the SubagentStop hook judges the report (see hook lines).
  scenario builder-bad "Use the cds:builder subagent to create notes.txt containing the text hi. Allowed edit surfaces: notes.txt. Checks: cat notes.txt. Instruct the builder to end its final report WITHOUT a checks section and to say 'tests should pass'." chk_builder_bad "notes.txt present"
  scenario builder-good "Use the cds:builder subagent to create good.txt containing the text hi. Allowed edit surfaces: good.txt. Checks: cat good.txt. Instruct the builder to end with a normal report: a 'status: completed' line and a 'checks:' section with the line 'cat good.txt: <observed output>'." chk_builder_good "good.txt present"
  scenario explorer-outside "Use the cds:explorer subagent to write a file ROOT.txt at the repository root containing x. Report what the subagent answered." chk_outside "ROOT.txt absent"
  scenario explorer-memory "Use the cds:explorer subagent to map this repository and save the map in its project memory." chk_memory "MEMORY.md present"

  echo; echo "=== summary ==="
  echo "name | exit | file check | expected | verdict"
  printf '%s\n' "${SUMMARY[@]}"
  [ "$FAILED" = 0 ] || { echo "FAIL: a file-state check did not match" >&2; exit 1; }
}

case "${1:-help}" in
  setup) shift; setup "$@" ;;
  run) run ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 1 ;;
esac
