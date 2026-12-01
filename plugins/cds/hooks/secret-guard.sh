#!/usr/bin/env bash
# PreToolUse secret-read guard for Read, Grep and Bash (hook JSON on stdin).
# Deny = exit 2 with a one-line reason on stderr. Uses jq when present; otherwise the
# same awk JSON-string decoder as guard.sh. With an unknown tool_name every field is checked.
input="$(cat)"

if command -v jq >/dev/null 2>&1; then
  get() { printf '%s' "$input" | jq -r ".$1 // empty" 2>/dev/null; }
else
  # Decode the JSON string value of key "$1" up to its unescaped closing quote.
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
fi

deny() { echo "cds secret-guard: $1 is a secret file; do not read it, ask the user to open it themselves if needed" >&2; exit 2; }

is_secret() { # basename or path
  local b="${1##*/}"; b="$(printf '%s' "$b" | tr 'A-Z' 'a-z')"
  case "$b" in
    .env.example|.env.sample|.env.template) return 1;;
    .env|.env.*|*.pem|*.key|*.p12|*.pfx|.netrc|.npmrc|.pypirc|credentials.json) return 0;;
    id_rsa*|id_ed25519*|id_ecdsa*) case "$b" in *.pub) return 1;; esac; return 0;;
  esac
  return 1
}

tool="$(get tool_name)"
set -f
case "$tool" in Read|Grep|Bash|"") ;; *) exit 0;; esac

if [ "$tool" = Read ] || [ -z "$tool" ]; then
  p="$(get tool_input.file_path)"; [ -n "$p" ] && is_secret "$p" && deny "$p"
fi
if [ "$tool" = Grep ] || [ -z "$tool" ]; then
  p="$(get tool_input.path)"; [ -n "$p" ] && is_secret "$p" && deny "$p"
fi
if [ "$tool" = Bash ] || [ -z "$tool" ]; then
  cmd="$(get tool_input.command)"
  reader=0; prev=""
  # Heuristic: a reader word anywhere plus a secret word, or "< secret". Words split on whitespace and ;|&<>().
  while IFS= read -r w; do
    w="${w//[\"\'\\]/}"
    [ -z "$w" ] && continue
    case "$w" in cat|less|more|head|tail|grep|sed|awk|source|.) reader=1;; esac
    if is_secret "$w"; then
      [ "$prev" = "<" ] && deny "$w"
      found="$w"
    fi
    prev="$w"
  done < <(printf '%s\n' "$cmd" | sed 's/</ < /g' | tr ' \t;|&>()' '\n\n\n\n\n\n\n\n')
  [ "$reader" = 1 ] && [ -n "${found:-}" ] && deny "$found"
fi
exit 0
