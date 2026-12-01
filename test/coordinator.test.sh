#!/usr/bin/env bash
# Deterministic tests for hooks/coordinator-guard.sh (modes edit and bash), with and without jq.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
G="$ROOT/plugins/cds/hooks/coordinator-guard.sh"
S="$(mktemp -d)"; trap 'rm -rf "$S"' EXIT
FAILS=0
fail() { echo "FAIL: $*" >&2; FAILS=$((FAILS+1)); }

# No-jq PATH: symlink the tools the script needs, except jq.
NOJQ="$S/nojq"; mkdir "$NOJQ"
for t in bash sed tr cat ls awk grep head dirname pwd env mktemp wc; do
  p="$(command -v "$t" 2>/dev/null)" && [ -x "$p" ] && ln -s "$p" "$NOJQ/$t"
done

esc() { local v="${1//\\/\\\\}"; v="${v//\"/\\\"}"; printf '%s' "${v//$'\n'/\\n}"; }

# payload <tool> <tool_input json> <top-level extra fields, each starting with a comma>
payload() { printf '{"session_id":"s","hook_event_name":"PreToolUse"%s,"tool_name":"%s","tool_input":%s,"tool_use_id":"t"}' "$3" "$1" "$2"; }

# run <mode> <payload> -> sets RC, ERR/OUT files; runs with and without jq via check
check() { # mode expect payload label
  local mode="$1" want="$2" pl="$3" label="$4" j rc p
  for j in 1 0; do
    [ "$j" = 1 ] && ! command -v jq >/dev/null 2>&1 && continue
    p="$PATH"; [ "$j" = 0 ] && p="$NOJQ"
    printf '%s' "$pl" | PATH="$p" "$G" "$mode" >"$S/out" 2>"$S/err"; rc=$?
    if [ "$want" = deny ]; then
      [ "$rc" = 2 ] || { fail "[jq=$j] expected deny (exit 2) got $rc: $label"; continue; }
      [ "$(wc -l <"$S/err" | tr -d ' ')" = 1 ] && [ ! -s "$S/out" ] || fail "[jq=$j] deny needs one-line stderr and no stdout: $label"
      case "$mode" in
        edit) grep -q 'coordinator mode: delegate this change to cds:builder' "$S/err" || fail "[jq=$j] wrong edit reason: $label";;
        bash) grep -q 'coordinator mode: delegate file changes to cds:builder' "$S/err" || fail "[jq=$j] wrong bash reason: $label";;
      esac
    else
      [ "$rc" = 0 ] && [ ! -s "$S/out" ] && [ ! -s "$S/err" ] || fail "[jq=$j] expected silent allow (exit 0) got $rc: $label"
    fi
  done
}

AG=',"agent_id":"a1","agent_type":"cds:builder"'
EMPTY=',"agent_id":""'
TYPEONLY=',"agent_type":"cds:orchestrator"'

# Edit / Write / NotebookEdit: main thread denied, subagent allowed.
for t in Edit Write NotebookEdit; do
  in='{"file_path":"a.txt","content":"x"}'
  check edit deny  "$(payload $t "$in" '')"        "$t main (agent_id absent)"
  check edit deny  "$(payload $t "$in" "$EMPTY")"  "$t main (agent_id empty)"
  check edit deny  "$(payload $t "$in" "$TYPEONLY")" "$t main (agent_type without agent_id)"
  check edit allow "$(payload $t "$in" "$AG")"     "$t subagent"
  check edit allow "$(printf '{"tool_name":"%s","tool_input":%s,"agent_id":"a1"}' $t "$in")" "$t subagent (agent_id after tool_input)"
done
# agent_id faked inside content must not count (top-level only).
check edit deny "$(payload Write '{"file_path":"a.txt","content":"\"agent_id\":\"x\""}' '')" "Write content fakes agent_id"
check edit deny "$(payload Write '{"agent_id":"x","file_path":"a.txt"}' '')" "nested agent_id key in tool_input"
check edit deny "$(payload Edit '{"file_path":"a.txt","new_string":"{\"agent_id\": \"x\"}"}' '')" "Edit new_string fakes agent_id"
check edit deny '{"tool_name":"Write","tool_input":{"file_path":"a","content":"}}, \"agent_id\": \"x\", {"}}' "Write content with braces fakes agent_id"
check edit deny '' "empty stdin"
check edit deny 'not json' "garbage stdin"
check edit deny "$(printf '{\n  "tool_name": "Write",\n  "tool_input": {"content": "a"},\n  "agent_id": ""\n}')" "pretty JSON empty agent_id"
check edit allow "$(printf '{\n  "tool_name": "Write",\n  "tool_input": {"content": "a"},\n  "agent_id" : "a9"\n}')" "pretty JSON subagent"

fp() { printf '{"file_path":"%s","content":"x"}' "$1"; }
# Exception: the main thread may Edit/Write a .cds/tasks/*.md file directly in that dir.
for t in Edit Write; do
  for f in .cds/tasks/feat.md /any/path/.cds/tasks/feat.md; do
    check edit allow "$(payload $t "$(fp "$f")" '')" "$t main allowed: $f"
  done
  for f in .cds/tasks/../src/a.md /x/.cds/tasks/../a.md .cds/tasks/sub/x.md .cds/tasks/x.txt .cds/tasks/.md.txt \
           src/.cds/tasksx/a.md .cds/tasksx/a.md .cds/tasks/ .cds/tasks .cds/other/a.md a.md src/a.md xcds/tasks/a.md; do
    check edit deny "$(payload $t "$(fp "$f")" '')" "$t main denied: $f"
  done
done
check edit deny "$(payload NotebookEdit '{"file_path":".cds/tasks/x.md","notebook_path":".cds/tasks/x.md"}' '')" "NotebookEdit on tasks file"
check edit deny "$(payload Write '{"file_path":"a.md","content":".cds/tasks/x.md"}' '')" "Write content mentions tasks file"
check edit deny "$(payload Write '{"content":"\"file_path\":\".cds/tasks/x.md\"","file_path":"a.md"}' '')" "Write content fakes file_path"
check edit allow "$(payload Write '{"content":"a","file_path":"/r/.cds/tasks/f.md"}' '')" "content before abs tasks file_path"
check edit allow "$(payload Write '{"file_path" : ".cds\/tasks\/x.md"}' '')" "escaped slashes tasks path"
for f in .cds/tasks/./x.md .cds/tasks//x.md .cds/tasks/x.md/ /r/.cds/tasks/..x.md; do
  check edit deny "$(payload Write "$(fp "$f")" '')" "Write main denied: $f"
done
check edit deny "$(payload write '{"file_path":".cds/tasks/x.md"}' '')" "lowercase tool_name"
check edit deny "$(payload Write '{"content":"\u0022file_path\u0022:\u0022.cds/tasks/x.md\u0022","file_path":"/r/src/a.js"}' '')" "unicode-escaped fake file_path"
check edit deny "$(payload Edit '{"old_string":"a","new_string":"\"file_path\":\"/r/.cds/tasks/a.md\"","file_path":"/r/a.js"}' '')" "Edit new_string fakes tasks path"
check edit deny '{"tool_input":{"content":"\"tool_name\":\"Write\"","file_path":"/r/.cds/tasks/a.md"},"tool_name":"NotebookEdit"}' "spoofed tool_name text before real NotebookEdit"

b() { payload Bash "{\"command\":\"$(esc "$1")\",\"description\":\"d\"}" "${2:-}"; }

# Bash: write/delete/discard cases denied on the main thread.
DENY=(
  'echo hi > out.txt' 'echo hi >> out.txt' 'echo hi>out.txt' 'cat a | tee out.txt' 'tee x'
  'sed -i s/a/b/ f' "sed -i '' s/a/b/ f" 'sed -i.bak s/a/b/ f' 'sed -ni 1p f' 'sed --in-place s/a/b/ f'
  'perl -pi -e s/a/b/ f' 'perl -i.bak -pe 1 f' 'perl -e "open(F,\">f\")"'
  'ln -s ../../src/a.js .cds/tasks/a.md' 'ln a b' 'rm -rf x' '/bin/rm x' 'sudo rm x' 'FOO=1 rm x' 'mv a b' 'cp a b' 'touch f' 'mkdir d'
  'git apply p.diff' 'patch -p1 < p.diff' 'git restore f' 'git reset --hard' 'git reset --hard HEAD~1'
  'git clean -fd' 'git stash' 'git stash push' 'git stash pop' 'git stash drop' 'git stash apply' 'git stash -u'
  'git checkout main' 'git checkout -b x' 'git checkout -- f' 'git switch main' 'git rebase main'
  'git -C repo reset --hard' 'git -C /x stash pop' 'git --no-pager checkout main'
  'python3 -c "open(\"f\",\"w\").write(\"x\")"' 'python -c "import os; os.remove(\"f\")"'
  'node -e "require(\"fs\").writeFileSync(\"f\",\"x\")"'
  'ls && rm x' 'ls; rm x' '(rm x)' 'echo $(rm x)' 'echo `rm x`' 'true || rm x' 'if true; then rm x; fi' "$(printf 'ls\nrm x')"
  'make test > out.txt' 'make test | tee build.out' 'npm test > /var/x.log2' 'echo x > /tmpfoo' 'echo x > /tmp/../etc/x'
  'npm test >& out.txt' 'echo x > "a b.txt"' 'echo x >'
  'git status && git reset --hard' 'echo `mv a b`' 'FOO=1 mv a b'
)
for c in "${DENY[@]}"; do check bash deny "$(b "$c")" "bash main: $c"; check bash deny "$(b "$c" "$EMPTY")" "bash main (empty agent_id): $c"; check bash allow "$(b "$c" "$AG")" "bash subagent: $c"; done

# Bash: read-only, check and allowed-capture commands pass.
ALLOW=(
  'ls' 'ls -la' 'git status' 'cat README.md' 'grep -rn foo src' 'git diff' 'git diff -- f' 'git log --oneline'
  'git add -A' 'git commit -m "rm file"' 'git stash list' 'git reset HEAD f' 'git checkout' 'git log --grep="a>b"'
  'echo "a > b"' "echo 'x > y; rm z'" 'echo rm' 'grep "rm" file' 'sed -n 1p f' 'sed -e s/a/b/ f' 'perl -Mstrict -e 1'
  'python3 -c "print(1)"' 'node -e "console.log(1)"'
  'npm test 2>&1' 'npm test >/dev/null 2>&1' 'cmd 2>/dev/null' 'cmd &>/dev/null' 'echo x >&2' 'echo x 1>&2'
  'npm test > test.log' 'npm test 2>&1 | tee run.log' 'npm test 2>&1 | tee /tmp/out.txt' 'make > /tmp/b.txt'
  'npm test | tee $TMPDIR/t.out' 'npm test > "$TMPDIR/t.out"' 'npm test > ${TMPDIR}/t.out' 'tee' 'ls | wc -l'
  'git status && git diff'
)
for c in "${ALLOW[@]}"; do check bash allow "$(b "$c")" "bash main: $c"; done
check bash allow "$(b 'ls' "$TYPEONLY")" "bash main with agent_type only, read-only"
check bash deny  "$(b 'rm x' "$TYPEONLY")" "bash main with agent_type only, write"
# command text that mentions agent_id must not make the main thread a subagent.
check bash deny "$(b 'echo "\"agent_id\":\"x\"" > f')" "bash command fakes agent_id"
check bash deny "$(printf '{"tool_name":"Bash","tool_input":{"command":"rm x","description":"\\"agent_id\\":\\"x\\""}}')" "bash description fakes agent_id"

[ "$FAILS" = 0 ] || { echo "$FAILS coordinator test(s) failed" >&2; exit 1; }
echo "PASS: coordinator tests"
