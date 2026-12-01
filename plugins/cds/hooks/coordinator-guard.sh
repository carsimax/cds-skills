#!/usr/bin/env bash
# PreToolUse coordinator guard (hook JSON on stdin), always active via hooks/hooks.json. Modes:
#   edit  Edit, Write, NotebookEdit: deny on the main thread (no top-level agent_id). Deterministic.
#         Exception: Edit/Write of a .cds/tasks/*.md file directly in that dir (the task file); the
#         path may not contain "..", and NotebookEdit never qualifies.
#   bash  Bash: on the main thread deny commands that write or delete files or discard working-tree
#         state. A tested heuristic over the command text, not a shell parser.
# A non-empty top-level agent_id (a subagent such as cds:builder) is always allowed; agent_type is ignored.
# Deny = exit 2 with a one-line reason on stderr. Uses jq when present; otherwise an awk scanner that
# reads agent_id only at the top level of the JSON (never from inside tool_input) and fails closed.
mode="${1:-}"
input="$(cat)"

if command -v jq >/dev/null 2>&1; then
  get() { printf '%s' "$input" | jq -r ".$1 // empty" 2>/dev/null; }
  has_agent() { [ -n "$(get agent_id)" ]; }
else
  # Decode the JSON string value of key "${1##*.}" up to its unescaped closing quote (as secret-guard.sh).
  get() { printf '%s' "$input" | awk -v key="${1##*.}" '
    { s = s $0 " " }
    END {
      if (!match(s, "\"" key "\"[ \t]*:[ \t]*\"")) exit
      p = RSTART + RLENGTH; out = ""
      while (p <= length(s)) {
        c = substr(s, p, 1)
        if (c == "\"") break
        if (c == "\\") {
          p++; d = substr(s, p, 1)
          if (d == "n") out = out "\n"
          else if (d == "t" || d == "r") out = out " "
          else if (d == "u") {
            v = 0; h = tolower(substr(s, p + 1, 4))
            for (k = 1; k <= 4; k++) v = v * 16 + index("0123456789abcdef", substr(h, k, 1)) - 1
            out = out (v > 0 && v < 128 ? sprintf("%c", v) : "?"); p += 4
          } else out = out d
        } else out = out c
        p++
      }
      printf "%s", out
    }'; }
  # Scan the JSON tracking string state and nesting depth; succeed only for a depth-1 key agent_id
  # whose value is not "", null or false. Anything unparseable finds nothing, so the caller denies.
  has_agent() { [ "$(printf '%s' "$input" | awk '
    { s = s $0 " " }
    END {
      n = length(s); i = 1; depth = 0
      while (i <= n) {
        c = substr(s, i, 1)
        if (c == "\"") {
          j = i + 1; str = ""
          while (j <= n) {
            d = substr(s, j, 1)
            if (d == "\\") { str = str substr(s, j, 2); j += 2; continue }
            if (d == "\"") break
            str = str d; j++
          }
          i = j + 1
          if (depth != 1) continue
          k = i; while (k <= n && substr(s, k, 1) ~ /[ \t\r\n]/) k++
          if (substr(s, k, 1) != ":") continue
          if (str != "agent_id") continue
          k++; while (k <= n && substr(s, k, 1) ~ /[ \t\r\n]/) k++
          v = substr(s, k, 1)
          if (v == "\"") { if (substr(s, k + 1, 1) != "\"") { print 1; exit } }
          else if (v != "" && substr(s, k, 4) != "null" && substr(s, k, 5) != "false") { print 1; exit }
          continue
        }
        if (c == "{" || c == "[") depth++
        else if (c == "}" || c == "]") depth--
        i++
      }
    }')" = 1 ]; }
fi

has_agent && exit 0

task_file() { # .cds/tasks/<name>.md, relative or under any prefix; no "..", no subdirectory
  case "$1" in *..*) return 1;; esac
  case "${1%/*}" in .cds/tasks|*/.cds/tasks) ;; *) return 1;; esac
  case "${1##*/}" in ?*.md) return 0;; esac
  return 1
}

case "$mode" in
  edit)
    case "$(get tool_name)" in Edit|Write) task_file "$(get tool_input.file_path)" && exit 0;; esac
    echo "coordinator mode: delegate this change to cds:builder" >&2; exit 2;;
  bash) ;;
  *) echo "coordinator-guard: unknown mode '$mode'" >&2; exit 2;;
esac

deny() { echo "coordinator mode: delegate file changes to cds:builder" >&2; exit 2; }

cmd="$(get tool_input.command)"
[ -z "$cmd" ] && exit 0

# Redirect or tee target that only captures check output: /dev/null, *.log, /tmp/*, $TMPDIR/*; never with "..".
ok_target() {
  case "$1" in *..*) return 1;; esac
  case "$1" in /dev/null|*.log|/tmp/*|'$TMPDIR'|'$TMPDIR'/*|'${TMPDIR}'|'${TMPDIR}'/*) return 0;; esac
  return 1
}

# Blank what quoting makes inert: inside quotes whitespace, ; | & < > become _ (and ( ) ` in single
# quotes, which do not expand); the quote characters are dropped. Result in $N.
neut() {
  local s="$1" o="" q="" c i n="${#1}"
  for ((i = 0; i < n; i++)); do
    c="${s:i:1}"
    if [ -n "$q" ]; then
      [ "$c" = "$q" ] && { q=""; continue; }
      if [ "$q" = '"' ] && [ "$c" = '\' ]; then o+="_"; i=$((i + 1)); continue; fi
      case "$c" in ' '|$'\t'|$'\n'|';'|'|'|'&'|'<'|'>') c=_;; esac
      if [ "$q" = "'" ]; then case "$c" in '('|')'|'`') c=_;; esac; fi
      o+="$c"
    else
      case "$c" in "'"|'"') q="$c"; continue;; esac
      o+="$c"
    fi
  done
  N="$o"
}
neut "$cmd"

set -f
# Output redirection: fd duplications (2>&1, >&2) and ok targets pass; any other target is a write.
rest="$N"
while [[ "$rest" == *'>'* ]]; do
  rest="${rest#*>}"; rest="${rest#>}"; rest="${rest#|}"
  amp=0; [[ "$rest" == '&'* ]] && { amp=1; rest="${rest#&}"; }
  rest="${rest#"${rest%%[![:space:]]*}"}"
  t="${rest%%[[:space:];|&<>()]*}"
  [ "$amp" = 1 ] && [[ "$t" =~ ^[0-9-]+$ ]] && continue
  [ -n "$t" ] && ok_target "$t" || deny
done

# Command words: split on ; | & ( ) ` and newlines, skip assignments and wrappers, judge the command word.
while IFS= read -r seg; do
  set -- $seg
  while [ $# -gt 0 ]; do
    case "$1" in
      [A-Za-z_]*=*|sudo|command|env|nohup|time|exec|xargs|builtin|if|then|else|elif|do|while|until|'!'|'{'|'}'|'{}'|-*) shift;;
      *) break;;
    esac
  done
  [ $# -eq 0 ] && continue
  c="${1##*/}"; shift
  case "$c" in
    rm|mv|cp|ln|touch|mkdir|patch) deny;;
    tee) for a in "$@"; do case "$a" in -*) ;; *) ok_target "$a" || deny;; esac; done;;
    sed) for a in "$@"; do case "$a" in -i*|--in-place*|-[a-zA-Z]*i*) deny;; esac; done;;
    perl|python|python[0-9]*|node|nodejs)
      flag=0
      for a in "$@"; do
        case "$c:$a" in
          perl:-i*|perl:-[pnla]*i*) deny;;
          perl:-e*|perl:-[a-zA-Z]*e*|python*:-c|node*:-e|node*:--eval|node*:-p) flag=1;;
        esac
      done
      [ "$flag" = 1 ] && printf '%s' "$cmd" | grep -Eq 'open|write|unlink|remove|rename|shutil|mkdir|rmtree|copy|fs\.' && deny;;
    git)
      while [ $# -gt 0 ]; do
        case "$1" in
          -C|-c|--git-dir|--work-tree|--namespace|--exec-path) shift; [ $# -gt 0 ] && shift;;
          -*) shift;;
          *) break;;
        esac
      done
      sub="${1:-}"; [ $# -gt 0 ] && shift
      case "$sub" in
        apply|restore|clean|rebase) deny;;
        reset) for a in "$@"; do [ "$a" = --hard ] && deny; done;;
        stash) case "${1:-}" in ''|-*|push|save|pop|drop|apply) deny;; esac;;
        checkout|switch) [ $# -gt 0 ] && deny;;
      esac;;
  esac
done < <(printf '%s\n' "$N" | tr ';|&()`' '\n\n\n\n\n\n')
exit 0
