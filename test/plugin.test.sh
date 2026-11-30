#!/usr/bin/env bash
# Structural tests for the cds plugin (plugins/cds) plus `claude plugin validate`.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P="$ROOT/plugins/cds"

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [ "$1" = "$2" ] || fail "$3: expected [$2] got [$1]"; }
fm_field() { awk -v k="$2" 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} index($0,k": ")==1{print substr($0,length(k)+3); exit}' "$1"; }

fm_block() { awk 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} {print}' "$1"; }

# ---------- expected sets ----------
SKILLS="comments commits coordinator debugging docs doctor dual-review gate guide init issues pr pr-chain review review-feedback tasks tui ui"
AGENTS="builder builder-isolated checker explorer orchestrator reviewer"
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
assert_eq "$(fm_field "$P/skills/coordinator/SKILL.md" disable-model-invocation)" true "coordinator disable-model-invocation"
fm_block "$P/skills/coordinator/SKILL.md" | grep -qE '^hooks:' || fail "coordinator lacks hooks block"
fm_block "$P/skills/coordinator/SKILL.md" | grep -qE 'type: *"?prompt' || fail "coordinator hook is not type prompt"
fm_block "$P/skills/coordinator/SKILL.md" | python3 -c '
import sys, re
t = sys.stdin.read()
ms = re.findall(r"matcher: *\"([^\"]*)\"", t)
assert len(ms) == 2 and "Edit" in ms[0] and ms[1] == "Bash", ms
assert len(re.findall(r"type: *prompt", t)) == 2, "two prompt handlers"
assert len(re.findall(r"continueOnBlock: *true", t)) == 2, "continueOnBlock true on both"
assert len(re.findall(r"agent_id", t)) >= 2, "both mention agent_id"
' || fail "coordinator hooks: two handlers (Edit, Bash) with agent_id and continueOnBlock true"
orch_tools=",$(fm_field "$P/agents/orchestrator.md" tools | tr -d ' '),"
case "$orch_tools" in *,Edit,*|*,Write,*) fail "orchestrator tools include Edit or Write";; esac
[ -n "$(fm_field "$P/agents/orchestrator.md" tools)" ] || fail "orchestrator tools empty"
assert_eq "$(fm_field "$P/agents/builder-isolated.md" isolation)" worktree "builder-isolated isolation"
assert_eq "$(fm_field "$P/agents/explorer.md" background)" true "explorer background"
[ "$(find "$P/evals" -mindepth 1 -maxdepth 1 -type d ! -name results | wc -l)" -ge 6 ] || fail "evals has fewer than 6 case dirs"
! grep -rq '^argument-hint' "$P/skills" || fail "argument-hint found in a skill"

# ---------- tasks skill, output style, removed pieces ----------
fm_block "$P/skills/tasks/SKILL.md" | grep -qF '.cds/**' || fail "tasks skill lacks paths: .cds/**"
for k in force-for-plugin keep-coding-instructions; do
  assert_eq "$(fm_field "$P/output-styles/cds.md" "$k")" true "output style $k"
done
assert_eq "$(fm_field "$P/output-styles/cds.md" name)" cds "output style name"
[ ! -e "$P/CLAUDE.md" ] || fail "plugins/cds/CLAUDE.md must not exist"
[ ! -e "$P/rules" ] || fail "plugins/cds/rules must not exist"
! grep -q 'hooks:' "$P"/agents/*.md || fail "agent frontmatter still has hooks"

# ---------- hooks.json ----------
H="$P/hooks/hooks.json"
[ -f "$H" ] || fail "missing hooks.json"
python3 -m json.tool "$H" >/dev/null || fail "hooks.json is not valid JSON"
python3 - "$H" <<'PY' || fail "hooks.json shape"
import json, sys
h = json.load(open(sys.argv[1]))["hooks"]
def need(c, m):
    if not c: sys.exit(m)
need({e["matcher"] for e in h.get("SubagentStop", [])} == {"^cds:builder$", "^cds:checker$", "^cds:reviewer$"}, "SubagentStop matchers")
need(len(h.get("Stop", [])) == 1, "Stop entry")
ifs = sorted({x.get("if") for e in h.get("PreToolUse", []) for x in e["hooks"]})
need(ifs == ["Bash(gh pr create *)", "Bash(git push *)"], "PreToolUse if rules: %s" % ifs)
need(all(e.get("matcher") == "Bash" for e in h["PreToolUse"]), "PreToolUse matcher Bash")
need(len(h.get("TaskCompleted", [])) >= 1, "TaskCompleted entry")
pts = [x for e in h["PreToolUse"] for x in e["hooks"]]
for rule in ifs:
    hs_ = [x for x in pts if x.get("if") == rule]
    need(sorted(x.get("type") for x in hs_) == ["agent", "prompt"] and all(x.get("prompt") for x in hs_), "%s needs one prompt and one agent handler" % rule)
    pr = next(x for x in hs_ if x["type"] == "prompt")
    ag = next(x for x in hs_ if x["type"] == "agent")
    need(pr.get("model") == "haiku", "%s prompt handler must use haiku" % rule)
    need(ag.get("timeout") == 60, "%s agent handler timeout 60" % rule)
    need("no stated reason" in ag["prompt"], "%s agent prompt lacks 'no stated reason'" % rule)
agp = [x["prompt"].split(". ", 1)[1] for x in pts if x["type"] == "agent"]
need(len(agp) == 2 and agp[0] == agp[1], "agent prompts must share the same tail after the first sentence")
hs = [x for k, evs in h.items() if k != "PreToolUse" for e in evs for x in e["hooks"]]
need(hs and all(x.get("type") == "prompt" and x.get("model") == "haiku" and x.get("prompt") for x in hs), "other handlers must be prompt/haiku")
PY

# ---------- README and doctor ----------
grep -qF '/plugin install cds@cds-skills' "$ROOT/README.md" || fail "README lacks plugin install command"
! grep -qE 'install\.sh|curl -fsSL' "$ROOT/README.md" || fail "README still mentions the old installer"
! grep -qiE 'manifest|installer' "$P/skills/doctor/SKILL.md" || fail "doctor still mentions manifest/installer"

# ---------- no stale names ----------
if grep -rnE --exclude=plugin.test.sh 'cds-[a-z]|/cds-' "$P" "$ROOT/test" | grep -v 'cds-skills'; then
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
