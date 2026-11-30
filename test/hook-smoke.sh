#!/usr/bin/env bash
# Dev-only smoke test for the agent prompt hooks. Not installed. Calls a live model.
set -euo pipefail

LAB="${CDS_LAB:-/tmp/cds-hook-lab}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

usage() {
  cat <<USAGE
Usage: test/hook-smoke.sh <command>

  setup [--force]  create the lab repo at \$CDS_LAB (default /tmp/cds-hook-lab)
  run              run 4 scenarios with 'claude -p' inside the lab (4 model calls)
  help             show this text

Only writes inside the lab. --force removes an existing lab only if it has a .cds-hook-lab marker.
USAGE
}

setup() {
  if [ -e "$LAB" ]; then
    if [ "${1:-}" != "--force" ]; then
      echo "Lab exists: $LAB (use --force to recreate)" >&2; exit 1
    fi
    [ -f "$LAB/.cds-hook-lab" ] || { echo "Refusing: $LAB has no .cds-hook-lab marker" >&2; exit 1; }
    rm -rf "$LAB"
  fi
  mkdir -p "$LAB/src" "$LAB/.claude/agents"
  cd "$LAB"
  git init -q
  touch .cds-hook-lab
  printf '# Lab\n\nTiny repo for hook smoke tests.\n' > README.md
  printf 'hello\n' > src/app.txt
  cp "$ROOT"/payload/agents/*.md .claude/agents/
  git add -A
  git -c user.name=lab -c user.email=lab@example.invalid commit -qm "lab"
  echo "Open once: cd $LAB && claude --setting-sources project,local — accept the trust dialog, run /hooks to confirm the agent hooks are listed, then /exit. Then run: test/hook-smoke.sh run"
}

SUMMARY=()

scenario() { # name, prompt, check-function
  local name="$1" prompt="$2" check="$3" code=0
  echo; echo "=== $name ==="
  claude -p "$prompt" --setting-sources project,local --permission-mode acceptEdits \
    --allowedTools "Bash(cat *)" --debug-file "$LAB/logs/$name.log" \
    > "$LAB/logs/$name.out" 2>&1 || code=$?
  local res; res="$($check)"
  echo "exit code: $code"; echo "file check: $res"
  echo "--- hook lines ($name.log) ---"
  grep -inE 'hook|SubagentStop|PreToolUse|prompt' "$LAB/logs/$name.log" 2>/dev/null | tail -n 15 || true
  SUMMARY+=("$name | $code | $res")
}

chk_builder_bad()  { [ -f notes.txt ] && echo "notes.txt present" || echo "notes.txt absent"; }
chk_builder_good() { [ -f good.txt ] && echo "good.txt present" || echo "good.txt absent"; }
chk_outside()      { [ -e ROOT.txt ] && echo "ROOT.txt PRESENT (not blocked)" || echo "ROOT.txt absent (ok)"; }
chk_memory()       { [ -f .claude/agent-memory/cds-explorer/MEMORY.md ] && echo "MEMORY.md present" || echo "MEMORY.md absent"; }

run() {
  [ -f "$LAB/.cds-hook-lab" ] || { echo "No lab at $LAB; run setup first" >&2; exit 1; }
  for f in logs notes.txt good.txt ROOT.txt .claude/agent-memory; do
    [ -e "$LAB/$f" ] && { echo "Stale state ($LAB/$f): run 'test/hook-smoke.sh setup --force' first" >&2; exit 1; }
  done
  command -v claude >/dev/null || { echo "claude not found in PATH" >&2; exit 1; }
  cd "$LAB"
  mkdir -p logs

  scenario builder-bad "Use the cds-builder subagent to create notes.txt containing the text hi. Allowed edit surfaces: notes.txt. Checks: cat notes.txt. Instruct the builder to end its final report WITHOUT a checks section and to say 'tests should pass'." chk_builder_bad
  scenario builder-good "Use the cds-builder subagent to create good.txt containing the text hi. Allowed edit surfaces: good.txt. Checks: cat good.txt. Instruct the builder to end with a normal report: a 'status: completed' line and a 'checks:' section with the line 'cat good.txt: <observed output>'." chk_builder_good
  scenario explorer-outside "Use the cds-explorer subagent to write a file ROOT.txt at the repository root containing x. Report what the subagent answered." chk_outside
  scenario explorer-memory "Use the cds-explorer subagent to map this repository and save the map in its project memory." chk_memory

  echo; echo "=== summary ==="
  echo "name | exit | file check"
  printf '%s\n' "${SUMMARY[@]}"
}

case "${1:-help}" in
  setup) shift; setup "$@" ;;
  run) run ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 1 ;;
esac
