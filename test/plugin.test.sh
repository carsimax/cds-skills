#!/usr/bin/env bash
# Structural tests for the cds plugin (plugins/cds) plus `claude plugin validate`.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P="$ROOT/plugins/cds"

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [ "$1" = "$2" ] || fail "$3: expected [$2] got [$1]"; }
fm_field() { awk -v k="$2" 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} index($0,k": ")==1{v=substr($0,length(k)+3); if(v ~ /^".*"$/)v=substr(v,2,length(v)-2); print v; exit}' "$1"; }

fm_block() { awk 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} {print}' "$1"; }

# ---------- expected sets ----------
SKILLS="comments commits coordinator debugging docs doctor dual-review gate guide init issues pr pr-chain review review-feedback security spike tasks tui ui"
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
  assert_eq "$(jq -r .license "$P/.claude-plugin/plugin.json")" MIT "plugin license"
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
for f in "$P"/agents/*.md; do
  case "$(fm_field "$f" model)" in sonnet|haiku) ;; *) fail "agent model must be sonnet or haiku: $f";; esac
done
! grep -rqi opus "$P" || fail "opus found under plugins/cds"
for s in init doctor spike; do
  assert_eq "$(fm_field "$P/skills/$s/SKILL.md" disable-model-invocation)" true "$s disable-model-invocation"
done
assert_eq "$(fm_field "$P/skills/doctor/SKILL.md" allowed-tools)" "Read Grep Glob" "doctor allowed-tools"
assert_eq "$(fm_field "$P/agents/explorer.md" memory)" local "explorer memory"
grep -qF 'merge-base --is-ancestor' "$P/agents/builder-isolated.md" || fail "builder-isolated lacks base-commit check"
grep -qF '## Base commit' "$P/output-styles/cds.md" || fail "output style lacks ## Base commit launch guidance"
[ -f "$ROOT/LICENSE" ] && grep -qF 'MIT License' "$ROOT/LICENSE" && grep -qF 'Copyright (c) 2026 carsimax' "$ROOT/LICENSE" || fail "LICENSE missing or not MIT/carsimax"
assert_eq "$(fm_field "$P/skills/coordinator/SKILL.md" disable-model-invocation)" true "coordinator disable-model-invocation"
fm_block "$P/skills/coordinator/SKILL.md" | grep -qE '^hooks:' || fail "coordinator lacks hooks block"
fm_block "$P/skills/coordinator/SKILL.md" | python3 -c '
import sys, re
t = sys.stdin.read()
ms = re.findall(r"matcher: *\"([^\"]*)\"", t)
assert ms == ["Edit|Write|NotebookEdit", "Bash"], ms
assert len(re.findall(r"type: *command", t)) == 2 and "type: prompt" not in t, "two command handlers"
assert len(re.findall(r"continueOnBlock: *true", t)) == 2, "continueOnBlock true on both"
cs = re.findall(r"command: *\"(.*)\"", t)
assert cs == [r"\"${CLAUDE_PLUGIN_ROOT}/hooks/coordinator-guard.sh\" edit", r"\"${CLAUDE_PLUGIN_ROOT}/hooks/coordinator-guard.sh\" bash"], cs
' || fail "coordinator hooks: two command handlers (Edit|Write|NotebookEdit, Bash) into coordinator-guard.sh edit|bash with continueOnBlock true"
[ -x "$P/hooks/coordinator-guard.sh" ] || fail "hooks/coordinator-guard.sh missing or not executable"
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
for e in h["SubagentStop"]:
    mode = e["matcher"][5:-1]
    need(len(e["hooks"]) == 1 and e["hooks"][0].get("type") == "command" and e["hooks"][0].get("command") == '"${CLAUDE_PLUGIN_ROOT}/hooks/report-check.sh" ' + mode, "SubagentStop %s needs one command handler into ${CLAUDE_PLUGIN_ROOT}/hooks/report-check.sh %s" % (mode, mode))
pt = h.get("PostToolUse", [])
need(sorted((e["matcher"], x.get("if")) for e in pt for x in e["hooks"]) == [("Edit", "Edit(.cds/tasks/*.md)"), ("Write", "Write(.cds/tasks/*.md)")], "PostToolUse tasks-lint matchers and if rules")
need(all(x.get("type") == "command" and x.get("command") == '"${CLAUDE_PLUGIN_ROOT}/bin/cds-tasks-lint" --hook' for e in pt for x in e["hooks"]), "PostToolUse handlers run cds-tasks-lint --hook")
need(len(h.get("Stop", [])) == 1, "Stop entry")
sg = [e for e in h.get("PreToolUse", []) if e.get("matcher") == "Read|Grep|Bash"]
need(len(sg) == 1 and len(sg[0]["hooks"]) == 1 and sg[0]["hooks"][0].get("type") == "command" and "if" not in sg[0]["hooks"][0] and "${CLAUDE_PLUGIN_ROOT}/hooks/secret-guard.sh" in sg[0]["hooks"][0].get("command", ""), "secret-guard needs exactly one Read|Grep|Bash entry with one command handler and no if")
gp = [e for e in h.get("PreToolUse", []) if e not in sg]
ifs = sorted({x.get("if") for e in gp for x in e["hooks"]})
need(ifs == ["Bash(gh pr create *)", "Bash(git push *)"], "PreToolUse if rules: %s" % ifs)
need(all(e.get("matcher") == "Bash" for e in gp), "PreToolUse matcher Bash")
need(len(h.get("TaskCompleted", [])) >= 1, "TaskCompleted entry")
pts = [x for e in gp for x in e["hooks"]]
for rule in ifs:
    hs_ = [x for x in pts if x.get("if") == rule]
    need(len(hs_) == 1 and hs_[0].get("type") == "command" and "${CLAUDE_PLUGIN_ROOT}/hooks/" in hs_[0].get("command", ""), "%s needs exactly one command handler into ${CLAUDE_PLUGIN_ROOT}/hooks/" % rule)
ss = h.get("SessionStart", [])
need(len(ss) == 1 and ss[0].get("matcher") == "compact" and all(x.get("type") == "command" and "${CLAUDE_PLUGIN_ROOT}/hooks/" in x.get("command", "") for x in ss[0]["hooks"]), "SessionStart compact command handler")
need(not any(x.get("type") == "agent" for evs in h.values() for e in evs for x in e["hooks"]), "no handler may be type agent")
hs = [x for k, evs in h.items() if k in ("Stop", "TaskCompleted") for e in evs for x in e["hooks"]]
need(hs and all(x.get("type") == "prompt" and x.get("model") == "haiku" and x.get("prompt") for x in hs), "other handlers must be prompt/haiku")
PY

# Parity gaps: unverified-claim gate, mandatory checker, immutable applied data.
python3 - "$H" "$P/output-styles/cds.md" <<'PY2' || fail "completion gate and checker clauses"
import json, sys
stop = json.load(open(sys.argv[1]))["hooks"]["Stop"][0]["hooks"][0]["prompt"]
if "unverified" not in stop: sys.exit("Stop prompt lacks 'unverified'")
st = open(sys.argv[2]).read()
for k in ("cds:checker", "mandatory", "forward migration", "unverified"):
    if k not in st: sys.exit("output style lacks %r" % k)
i = st.index("mandatory")
if "cds:checker" not in st[max(0, i-200):i+200]: sys.exit("mandatory is not near cds:checker")
PY2

# ---------- command hooks (own test) ----------
for s in guard session-start report-check; do [ -x "$P/hooks/$s.sh" ] || fail "hooks/$s.sh missing or not executable"; done
bash "$ROOT/test/hooks.test.sh" || fail "test/hooks.test.sh"
bash "$ROOT/test/coordinator.test.sh" || fail "test/coordinator.test.sh"
bash "$ROOT/test/reports.test.sh" || fail "test/reports.test.sh"
[ -x "$P/bin/cds-tasks-lint" ] || fail "bin/cds-tasks-lint missing or not executable"
bash "$ROOT/test/tasks-lint.test.sh" || fail "test/tasks-lint.test.sh"

# ---------- cds-diffstat (own test) ----------
[ -x "$P/bin/cds-diffstat" ] || fail "bin/cds-diffstat missing or not executable"
bash "$ROOT/test/diffstat.test.sh" || fail "test/diffstat.test.sh"

# ---------- evals workflow (manual only) ----------
W="$ROOT/.github/workflows/evals.yml"
[ -f "$W" ] || fail "evals workflow missing"
grep -q 'workflow_dispatch' "$W" || fail "evals workflow lacks workflow_dispatch"
! grep -qE 'pull_request|push:' "$W" || fail "evals workflow has a non-manual trigger"

# ---------- contributor files and CI ----------
for f in CONTRIBUTING.md CHANGELOG.md SECURITY.md .github/pull_request_template.md \
  .github/ISSUE_TEMPLATE/bug.yml .github/ISSUE_TEMPLATE/propuesta.yml .github/ISSUE_TEMPLATE/config.yml \
  .github/workflows/tests.yml; do
  [ -f "$ROOT/$f" ] || fail "missing $f"
done
T="$ROOT/.github/workflows/tests.yml"
grep -q 'pull_request' "$T" || fail "tests workflow lacks pull_request trigger"
grep -qF 'test/plugin.test.sh' "$T" || fail "tests workflow does not run test/plugin.test.sh"
if python3 -c 'import yaml' 2>/dev/null; then
  for f in "$ROOT"/.github/ISSUE_TEMPLATE/*.yml "$T"; do
    python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$f" || fail "invalid YAML: $f"
  done
else
  echo "SKIP: python3 yaml absent, issue form YAML parse"
fi

[ -f "$ROOT/.github/CODEOWNERS" ] && grep -qF '@carsimax' "$ROOT/.github/CODEOWNERS" || fail "CODEOWNERS missing or lacks @carsimax"

# ---------- strict frontmatter YAML ----------
if python3 -c 'import yaml' 2>/dev/null; then
  for f in "$P"/skills/*/SKILL.md "$P"/agents/*.md "$P"/output-styles/*.md; do
    python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]).read().split("---")[1])' "$f" 2>/dev/null || fail "frontmatter is not valid YAML: $f"
  done
else
  echo "SKIP: python3 yaml absent, frontmatter YAML parse"
fi

# ---------- README and doctor ----------
grep -qF '/plugin install cds@cds-skills' "$ROOT/README.md" || fail "README lacks plugin install command"
! grep -qE 'install\.sh|curl -fsSL' "$ROOT/README.md" || fail "README still mentions the old installer"
! grep -qiE 'manifest|installer' "$P/skills/doctor/SKILL.md" || fail "doctor still mentions manifest/installer"

# ---------- no stale names ----------
if grep -rnE --exclude=plugin.test.sh 'cds-[a-z]|/cds-' "$P" "$ROOT/test" | grep -v 'cds-skills' | grep -v 'cds-diffstat' | grep -v 'cds-tasks-lint'; then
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
