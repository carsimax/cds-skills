#!/usr/bin/env bash
# Structural tests for the cds plugin (plugins/cds) plus `claude plugin validate`.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P="$ROOT/plugins/cds"

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [ "$1" = "$2" ] || fail "$3: expected [$2] got [$1]"; }
fm_field() { awk -v k="$2" 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} index($0,k": ")==1{print substr($0,length(k)+3); exit}' "$1"; }

# ---------- expected sets ----------
SKILLS="comments commits debugging doc""s doctor gate init issues pr pr-chain review review-feedback tui ui"
AGENTS="builder checker explorer reviewer"
assert_eq "$(find "$P/skills" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort | tr '\n' ' ')" "$(echo $SKILLS | tr ' ' '\n' | sort | tr '\n' ' ')" "skill dirs"
assert_eq "$(find "$P/agents" -maxdepth 1 -name '*.md' -exec basename {} .md \; | sort | tr '\n' ' ')" "$(echo $AGENTS | tr ' ' '\n' | sort | tr '\n' ' ')" "agent files"

# ---------- manifests ----------
[ -f "$ROOT/.claude-plugin/marketplace.json" ] || fail "missing marketplace.json"
[ -f "$P/.claude-plugin/plugin.json" ] || fail "missing plugin.json"
if command -v jq >/dev/null 2>&1; then
  assert_eq "$(jq -r .name "$ROOT/.claude-plugin/marketplace.json")" cds-skills "marketplace name"
  assert_eq "$(jq -r '.plugins[0].name + " " + .plugins[0].source' "$ROOT/.claude-plugin/marketplace.json")" "cds ./plugins/cds" "marketplace plugin"
  assert_eq "$(jq -r .name "$P/.claude-plugin/plugin.json")" cds "plugin name"
  jq -e '.version and .description' "$P/.claude-plugin/plugin.json" >/dev/null || fail "plugin.json lacks version/description"
else
  echo "SKIP: jq absent, manifest field assertions"
fi

# ---------- frontmatter ----------
for f in "$P"/skills/*/SKILL.md; do
  [ "$(head -n 1 "$f")" = "---" ] || fail "no frontmatter: $f"
  assert_eq "$(fm_field "$f" name)" "$(basename "$(dirname "$f")")" "skill name ($f)"
  d="$(fm_field "$f" description)"
  [ -n "$d" ] && [ "${#d}" -le 1024 ] || fail "description empty or over 1024 chars: $f"
done
for f in "$P"/agents/*.md; do
  assert_eq "$(fm_field "$f" name)" "$(basename "$f" .md)" "agent name ($f)"
  [ -n "$(fm_field "$f" description)" ] || fail "agent description empty: $f"
done
for s in init doctor; do
  assert_eq "$(fm_field "$P/skills/$s/SKILL.md" disable-model-invocation)" true "$s disable-model-invocation"
done
assert_eq "$(fm_field "$P/skills/doctor/SKILL.md" allowed-tools)" "Read Grep Glob" "doctor allowed-tools"
assert_eq "$(fm_field "$P/agents/explorer.md" memory)" project "explorer memory"
! grep -rq '^argument-hint' "$P/skills" || fail "argument-hint found in a skill"

# --- hook assertions: drop this block when T6 removes agent hooks ---
if grep -q '^hooks:' "$P/agents/builder.md"; then
  grep -q '^ *- type: prompt$' "$P/agents/explorer.md" || fail "explorer missing prompt hook"
  for a in builder checker reviewer; do
    grep -q '^  Stop:$' "$P/agents/$a.md" || fail "$a missing Stop hook"
    grep -q '^ *prompt: .*last_assistant_message' "$P/agents/$a.md" || fail "$a Stop prompt missing last_assistant_message"
  done
fi
# --- end hook assertions ---

# ---------- no stale names ----------
if grep -rnE --exclude-dir=.claude-plugin 'cds-(builder|explorer|checker|reviewer|init|doctor)|/cds-' "$P" "$ROOT/test/hook-smoke.sh"; then
  fail "stale unscoped names found"
fi

# ---------- claude plugin validate ----------
if command -v claude >/dev/null 2>&1; then
  (cd "$ROOT" && claude plugin validate .) || fail "claude plugin validate ."
  (cd "$ROOT" && claude plugin validate plugins/cds) || fail "claude plugin validate plugins/cds"
else
  echo "SKIP: claude not on PATH, plugin validate"
fi

echo "PASS: all cds plugin tests"
