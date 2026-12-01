#!/usr/bin/env bash
# Deterministic tests for the command hooks (guard.sh, session-start.sh). No model calls.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HK="$ROOT/plugins/cds/hooks"
S="$(mktemp -d)"; trap 'rm -rf "$S"' EXIT
FAILS=0
fail() { echo "FAIL: $*" >&2; FAILS=$((FAILS+1)); }

# No-jq PATH: symlink the tools the scripts need, except jq.
NOJQ="$S/nojq"; mkdir "$NOJQ"
for t in bash git sed tr cat ls awk grep head dirname pwd env mktemp wc; do
  p="$(command -v "$t" 2>/dev/null)" && [ -x "$p" ] && ln -s "$p" "$NOJQ/$t"
done

# Temp repos: one on main, one on a feature branch.
mkrepo() { git init -q -b "$2" "$1" && git -C "$1" -c user.email=t@t -c user.name=t commit -q --allow-empty -m i; }
mkrepo "$S/onmain" main
mkrepo "$S/onfeat" feat

# Realistic payload: description follows command, tool_use_id follows tool_input.
json() { printf '{"session_id":"s","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"%s","description":"%s"},"tool_use_id":"t"}' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')" "${DESC:-d}"; }

# run_guard <mode> <cwd> <command> <withjq:1|0>; prints exit code
run_guard() {
  local p="$PATH"; [ "$4" = 0 ] && p="$NOJQ"
  (cd "$2" && json "$3" | PATH="$p" "$HK/guard.sh" "$1" >"$S/out" 2>"$S/err"); echo $?
}

check() { # mode cwd expect command [description]
  local mode="$1" cwd="$2" want="$3" cmd="$4" j rc DESC="${5:-d}"
  for j in 1 0; do
    [ "$j" = 1 ] && ! command -v jq >/dev/null 2>&1 && continue
    rc="$(run_guard "$mode" "$cwd" "$cmd" "$j")"
    if [ "$want" = deny ]; then
      [ "$rc" = 2 ] || { fail "[jq=$j] expected deny (exit 2) got $rc: $cmd"; continue; }
      [ "$(wc -l <"$S/err" | tr -d ' ')" = 1 ] && [ ! -s "$S/out" ] || fail "[jq=$j] deny needs a one-line stderr and no stdout: $cmd"
    else
      [ "$rc" = 0 ] || fail "[jq=$j] expected allow (exit 0) got $rc: $cmd"
    fi
  done
}

F="$S/onfeat"; M="$S/onmain"
for c in 'git push --force' 'git push -f origin feat' 'git push origin +feat' \
         'git push --force-with-lease origin main' 'git push origin main' 'git push origin HEAD:master' \
         'git push --no-verify origin feat' 'git push origin feat && git push origin main'; do
  check push "$F" deny "$c"
done
for c in 'git push --force-with-lease origin feat' 'git push origin feat' 'git push -u origin feat'; do
  check push "$F" allow "$c"
done
check push "$M" deny  'git push'
check push "$F" deny  "git -C $M push origin main"
check push "$F" deny  "git -C $F push -f origin feat"
check push "$F" deny  "git -C $F push --force origin feat"
check push "$F" allow "git -c user.name=x push origin feat"
check push "$F" deny  "git -c user.name=x push origin main"
check push "$F" deny  "git --git-dir=$M/.git push origin main"
check push "$F" deny  "git --no-pager push --no-verify origin feat"
check push "$F" deny  "git -C $M push"
check push "$M" allow "git -C $F push"
check push "$F" allow "git -C $F push origin feat"
check push "$F" allow 'git push'
check push "$S" allow 'git push'   # not a repo: git fails, allow
check pr "$F" deny  'gh pr create --fill'
check pr "$F" deny  'gh pr create --fill-first'
check pr "$F" allow 'gh pr create --fill --draft'
check pr "$F" allow 'gh pr create --title x'

# Regressions found by independent verification (realistic payload, both jq modes).
check push "$F" deny  'git push origin main'
check push "$F" deny  'git push --mirror origin'
check push "$F" deny  'git push --all origin'
check push "$M" deny  'git push -o ci.skip origin'
check push "$M" deny  'git push --push-option x origin'
check push "$M" deny  'git push --receive-pack x origin'
check push "$M" deny  'git push --exec x origin'
check push "$F" deny  'git push --repo=origin main'
check push "$F" deny  'git push --repo origin main'
check push "$M" deny  'git push origin @'
check push "$F" deny  'git push origin @:main'
check push "$F" deny  'git push origin heads/main'
check push "$F" allow 'git push -o ci.skip origin feat'
check push "$F" allow 'git push --repo=origin feat'
check push "$F" allow 'git push origin feat' 'update main docs'
check push "$F" deny  'git push origin main' 'no force here'
check pr "$F" deny  'gh pr create -f'
check pr "$F" deny  'gh pr create --fill' 'add --draft later'
check pr "$F" allow 'gh pr create --fill --draft' 'x'
check pr "$F" allow 'gh pr create --title x --body y' 'uses --fill words'

# S4 secret-guard: tool_name picks the field (Read file_path, Grep path, Bash command).
sgjson() { # tool value
  local v; v="$(printf '%s' "$2" | sed 's/\\/\\\\/g; s/"/\\"/g')"
  case "$1" in
    Read) printf '{"session_id":"s","tool_name":"Read","tool_input":{"file_path":"%s","limit":5},"tool_use_id":"t"}' "$v";;
    Grep) if [ -n "$2" ]; then printf '{"session_id":"s","tool_name":"Grep","tool_input":{"pattern":"x","path":"%s"},"tool_use_id":"t"}' "$v"
          else printf '{"session_id":"s","tool_name":"Grep","tool_input":{"pattern":"x"},"tool_use_id":"t"}'; fi;;
    Bash) printf '{"session_id":"s","tool_name":"Bash","tool_input":{"command":"%s","description":"d"},"tool_use_id":"t"}' "$v";;
  esac
}
sg() { # tool expect value; runs with and without jq
  local j rc p
  for j in 1 0; do
    [ "$j" = 1 ] && ! command -v jq >/dev/null 2>&1 && continue
    p="$PATH"; [ "$j" = 0 ] && p="$NOJQ"
    sgjson "$1" "$3" | PATH="$p" "$HK/secret-guard.sh" >"$S/out" 2>"$S/err"; rc=$?
    if [ "$2" = deny ]; then
      [ "$rc" = 2 ] || { fail "[jq=$j] secret-guard expected deny got $rc: $1 $3"; continue; }
      [ "$(wc -l <"$S/err" | tr -d ' ')" = 1 ] && [ ! -s "$S/out" ] || fail "[jq=$j] secret-guard deny needs one-line stderr, no stdout: $1 $3"
    else
      [ "$rc" = 0 ] || fail "[jq=$j] secret-guard expected allow got $rc: $1 $3"
    fi
  done
}
for f in .env .env.local .env.production /a/b/.env credentials.json .netrc .npmrc .pypirc server.pem a/tls.key id_rsa id_rsa_work id_ed25519 id_ecdsa cert.p12 cert.pfx '/home/u/my dir/.env'; do
  sg Read deny "$f"; sg Grep deny "$f"
done
for f in .env .env.local /a/b/.env credentials.json .netrc .npmrc .pypirc server.pem a/tls.key id_rsa id_rsa_work id_ed25519 id_ecdsa cert.p12 cert.pfx; do
  sg Bash deny "cat $f"
done
for f in .env.example .env.sample .env.template id_rsa.pub id_ed25519.pub README.md src/env.ts package.json; do
  sg Read allow "$f"; sg Grep allow "$f"; sg Bash allow "cat $f"
done
sg Grep allow ''
sg Grep allow 'src'
sg Bash allow 'ls -la'
sg Bash allow 'git status'
sg Bash allow 'echo .env'
sg Bash allow 'cp .env.example .env'
sg Bash allow 'cat ~/.ssh/id_rsa.pub'
for c in 'less .env' 'more .env' 'head -n1 .env' 'tail .env' 'grep KEY .env' 'sed -n 1p .env' 'awk 1 .env' 'source .env' '. .env' 'cat < .env' 'cat <.env' 'x=$(cat .env)' 'ls && cat ./.env' 'cat "id_rsa"' 'cat ~/.ssh/id_ed25519' '< .env'; do
  sg Bash deny "$c"
done
for c in 'cat .ENV' 'cat "$HOME/.netrc"' "bash -c 'cat .env'" 'cat .en""v' 'cat $(echo .env)' 'exec 3< .env'; do sg Bash deny "$c"; done
sg Read deny 'A/.ENV.Local'; sg Read allow 'x/.env.EXAMPLE'
sgraw() { local j rc p; for j in 1 0; do p="$PATH"; [ "$j" = 0 ] && p="$NOJQ"
    printf '%s' "$2" | PATH="$p" "$HK/secret-guard.sh" >"$S/out" 2>"$S/err"; rc=$?
    if [ "$1" = deny ]; then [ "$rc" = 2 ] || fail "[jq=$j] raw expected deny: $2"
    else [ "$rc" = 0 ] && [ ! -s "$S/out" ] && [ ! -s "$S/err" ] || fail "[jq=$j] raw expected silent allow: $2"; fi; done; }
sgraw deny '{"tool_name":"Read","tool_input":{"file_path":"\/a\/.env"}}'
sgraw deny '{"tool_name":"Read","tool_input":{"file_path":".env"}}'
sgraw deny '{"tool_name":"Read","tool_input":{"note":"\"file_path\":\"a.txt\"","file_path":".env"}}'
sgraw deny '{ "tool_input" : { "file_path" : "x/.env" } , "tool_name" : "Read" }'
sgraw deny '{"tool_name":"Bash","tool_input":{"command":"ls\ncat .env"}}'
sgraw deny '{"tool_name":"Bash","tool_input":{"command":"cat\t\".env\""}}'
sgraw allow '{"tool_name":"Edit","tool_input":{"file_path":".env"}}'
sgraw allow '{"tool_name":"Grep","tool_input":{"pattern":".env"}}'
sgraw allow 'not json'

# S2 SessionStart
ss() { # project dir -> stdout plus exit code
  (cd "$S" && CLAUDE_PROJECT_DIR="$1" "$HK/session-start.sh" </dev/null 2>"$S/err"); echo "rc=$?"
}
mkdir -p "$S/proj/.cds/tasks" "$S/empty/.cds/tasks"
out="$(ss "$S/empty")"; [ "$out" = "rc=0" ] || fail "no task files: expected no output and exit 0, got [$out]"
touch "$S/proj/.cds/tasks/feat-x.md"
out="$(ss "$S/proj")"
case "$out" in *feat-x.md*"## Log"*rc=0) ;; *) fail "task files: reminder must name the file, mention '## Log', exit 0; got [$out]";; esac
out="$(cd "$S/proj" && env -u CLAUDE_PROJECT_DIR "$HK/session-start.sh" </dev/null)"
case "$out" in *feat-x.md*) ;; *) fail "pwd fallback failed";; esac

[ "$FAILS" = 0 ] || { echo "$FAILS hook test(s) failed" >&2; exit 1; }
echo "PASS: hook tests"
