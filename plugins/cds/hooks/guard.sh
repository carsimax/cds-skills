#!/usr/bin/env bash
# PreToolUse guard. Usage: guard.sh push|pr   (hook JSON on stdin)
# Deny = exit 2 with a one-line reason on stderr. Uses jq when present; otherwise
# a conservative sed extraction (it scans more text, so it blocks at least as much).
mode="${1:-}"
input="$(cat)"

if command -v jq >/dev/null 2>&1; then
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)"
else
  # Decode the JSON string value of "command" up to its unescaped closing quote.
  cmd="$(printf '%s' "$input" | awk '
    { s = s $0 " " }
    END {
      if (!match(s, /"command"[ \t]*:[ \t]*"/)) exit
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
    }')"
fi

deny() { echo "cds guard: $1" >&2; exit 2; }
clean() { local w="${1//[\"\'\\{\}]/}"; printf '%s' "${w%,}"; }
is_protected() { # branch name or refspec target
  local t="${1##*:}"; t="${t#+}"; t="${t#refs/heads/}"; t="${t#heads/}"
  case "$t" in main|master) return 0;; HEAD|@|"") case "$(git "${GITOPTS[@]}" symbolic-ref --short -q HEAD 2>/dev/null)" in main|master) return 0;; esac;; esac
  return 1
}

check_push() { # words of one segment, after "git push"
  local w refspecs=0 force=0 first=1 skip=0   # first=1: next positional is the remote (--repo clears it)
  for w in "$@"; do
    if [ "$skip" = 1 ]; then skip=0; continue; fi
    case "$w" in
      --force|--force-if-includes) force=1;;
      --force-with-lease|--force-with-lease=*) ;;
      --no-verify) deny "git push --no-verify skips the hooks; run without it";;
      --mirror|--all) deny "git push $w can update main or master; push a named branch";;
      --repo=*) first=0;;
      --repo) first=0; skip=1;;
      -o|--push-option|--receive-pack|--exec) skip=1;;
      --*) ;;
      -?*) case "$w" in -*f*) force=1;; esac;;
      *) if [ "$first" = 1 ]; then first=0; continue; fi
         refspecs=$((refspecs+1))
         case "$w" in +*) deny "force push (+refspec) is blocked";; esac
         is_protected "$w" && deny "direct push to main or master is blocked; use a branch and a PR";;
    esac
  done
  [ "$force" = 1 ] && deny "force push is blocked"
  if [ "$refspecs" -eq 0 ] && is_protected HEAD; then
    deny "push from main or master is blocked; use a branch and a PR"
  fi
  return 0
}

check_pr() {
  local w fill=0 draft=0
  for w in "$@"; do
    case "$w" in --fill|--fill-first|-f) fill=1;; --draft|-d) draft=1;; esac
  done
  [ "$fill" = 1 ] && [ "$draft" = 0 ] && deny "gh pr create --fill/--fill-first needs --draft; write the title and body"
  return 0
}

set -f
GITOPTS=()
while IFS= read -r seg; do
  words=(); for w in $seg; do words+=("$(clean "$w")"); done
  for i in "${!words[@]}"; do
    case "$mode" in
      push) [ "${words[i]}" = git ] || continue
            GITOPTS=(); j=$((i+1))
            while [ "$j" -lt "${#words[@]}" ]; do
              case "${words[j]}" in
                -C|-c|--git-dir|--work-tree|--namespace|--super-prefix) GITOPTS+=("${words[j]}" "${words[j+1]:-}"); j=$((j+2));;
                -*) GITOPTS+=("${words[j]}"); j=$((j+1));;
                *) break;;
              esac
            done
            [ "${words[j]:-}" = push ] && { check_push "${words[@]:j+1}"; break; };;
      pr) [ "${words[i]}" = gh ] && [ "${words[i+1]:-}" = pr ] && [ "${words[i+2]:-}" = create ] && { check_pr "${words[@]:i+3}"; break; };;
    esac
  done
done < <(printf '%s\n' "$cmd" | sed 's/&&/\n/g; s/||/\n/g; s/[;|&]/\n/g')
exit 0
