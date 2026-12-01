#!/usr/bin/env bash
# SubagentStop report shape check. Usage: report-check.sh builder|checker|reviewer
# Hook JSON on stdin (last_assistant_message, stop_hook_active). Fail = exit 2 with a
# one-line reason on stderr. Uses jq when present, otherwise an awk string decoder
# (decodes \n and escaped quotes so the line checks below work either way).
#
# Rules, in order:
#   1. stop_hook_active true -> allow.
#   2. Not a report -> allow. "Looks like a report" is this marker rule, per agent:
#        builder:  a line starting with `status:` or `checks:` (markdown bold/bullets ignored)
#        checker:  a verdict line `<id>: met|unmet|unverified` (id has no spaces)
#        reviewer: a `"lens"`, `"rows"` or `"summary"` key, or a ```json fence
#      A message with none of its markers (short closing text) is allowed.
#   3. builder: `status:` is completed|partial|blocked|needs_decision. blocked and
#      needs_decision need nothing more. Otherwise the `checks:` section (lines up to the
#      next `summary|files_changed|risks|question|blockers|advisories|scratch:` header)
#      needs one `<command>: <result>` line, and no check may have an empty result, or the
#      result "should pass" or "not run" without a reason. A completed report may omit
#      checks only when it states none were assigned: "no checks ... assigned|listed",
#      "listed|assigned no checks", or "none assigned" (so "checks: none assigned" and
#      "checks: n/a, the brief listed no checks" pass; a bare "checks: none" does not).
#   4. checker: every verdict line carries evidence: text after the verdict word, or on the
#      next line when that line is not itself a verdict.
#   5. reviewer: one JSON object with keys lens, rows, summary (fenced or with text around
#      it). With python3 the object is parsed. Without python3 a structural check applies:
#      the three keys with the right value starts, and balanced {} and [] counts.
mode="${1:-}"
input="$(cat)"

deny() { echo "cds report: $1" >&2; exit 2; }
case "$mode" in builder|checker|reviewer) ;; *) deny "usage: report-check.sh builder|checker|reviewer";; esac

# decode <key>: string value of a top-level key, JSON escapes resolved
decode() {
  printf '%s' "$input" | awk -v k="$1" '
    { s = s $0 " " }
    END {
      if (!match(s, "\"" k "\"[ \t]*:[ \t]*\"")) exit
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
            for (j = 1; j <= 4; j++) v = v * 16 + index("0123456789abcdef", substr(h, j, 1)) - 1
            out = out (v > 0 && v < 128 ? sprintf("%c", v) : "?"); p += 4
          } else out = out d
        } else out = out c
        p++
      }
      printf "%s", out
    }'
}

if command -v jq >/dev/null 2>&1; then
  active="$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null)"
  msg="$(printf '%s' "$input" | jq -r '.last_assistant_message // empty' 2>/dev/null)"
else
  # An unescaped "stop_hook_active": true; the message text has its quotes escaped, so it cannot fake this.
  if printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then active=true; else active=false; fi
  msg="$(decode last_assistant_message)"
fi
[ "$active" = true ] && exit 0
[ -n "$msg" ] || exit 0

# Lowercased lines without markdown bold/backticks, list bullets or heading marks.
lines=()
while IFS= read -r l; do lines+=("$l"); done < <(printf '%s\n' "$msg" | tr 'A-Z' 'a-z' | sed 's/[*`]//g; s/^[[:space:]>#-]*//; s/[[:space:]]*$//')

VERDICT='^[a-z0-9_.#/-]+:[[:space:]]*(met|unmet|unverified)([^a-z0-9_]|$)'
is_verdict() { printf '%s' "$1" | grep -Eq "$VERDICT" && ! printf '%s' "$1" | grep -Eq '^(blockers|advisories|scratch):'; }
HEADER='^(summary|files_changed|risks?|question|blockers|advisories|scratch):'

report_builder() {
  local l st="" marker=0 in_checks=0 valid=0 bad=0 res first
  for l in "${lines[@]}"; do
    case "$l" in
      status:*) marker=1; in_checks=0; st="${l#status:}"; st="${st#"${st%%[![:space:]]*}"}"; st="${st%%[^a-z_]*}";;
      checks:*) marker=1; in_checks=1; l="${l#checks:}"; l="${l#"${l%%[![:space:]]*}"}"; [ -n "$l" ] || continue;;
    esac
    [ "$in_checks" = 1 ] || continue
    printf '%s' "$l" | grep -Eq "$HEADER" && { in_checks=0; continue; }
    [ -n "$l" ] || continue
    case "$l" in
      *": "*) res="${l#*: }"
              if printf '%s' "$res" | grep -Eq '^(should pass|not run)?[[:space:].!]*$|^should pass'; then bad=1; else valid=$((valid+1)); fi;;
      *:) bad=1;;
    esac
  done
  [ "$marker" = 1 ] || return 0
  case "$st" in
    completed|partial) ;;
    blocked|needs_decision) return 0;;
    *) deny "builder report needs a status: line with completed, partial, blocked or needs_decision";;
  esac
  [ "$bad" = 0 ] || deny "builder report has a check with no observed result (empty, 'should pass', or 'not run' without a reason)"
  [ "$valid" -gt 0 ] && return 0
  printf '%s' "$msg" | grep -Eqi 'no checks?[^.]{0,40}(assigned|listed)|(listed|assigned) no checks?|none assigned' && [ "$st" = completed ] && return 0
  deny "builder report needs a checks: section with at least one '<command>: <observed result>' line"
}

report_checker() {
  local i n=${#lines[@]} seen=0 rest j
  for ((i = 0; i < n; i++)); do
    is_verdict "${lines[i]}" || continue
    seen=1
    rest="$(printf '%s' "${lines[i]}" | sed -E 's/^[^:]+:[[:space:]]*(met|unmet|unverified)//; s/[^a-z0-9]//g')"
    [ -n "$rest" ] && continue
    for ((j = i + 1; j < n; j++)); do [ -n "${lines[j]}" ] && break; done
    [ "$j" -lt "$n" ] && ! is_verdict "${lines[j]}" && ! printf '%s' "${lines[j]}" | grep -Eq "$HEADER" && continue
    deny "checker verdict '${lines[i]%%:*}' has no evidence (command output or path:line)"
  done
  return 0
}

report_reviewer() {
  printf '%s' "$msg" | grep -Eq '"(lens|rows|summary)"|```json' || return 0
  local k
  if command -v python3 >/dev/null 2>&1; then
    printf '%s' "$msg" | python3 -I -c '
import sys, json
t = sys.stdin.read(); d = json.JSONDecoder(); i = 0
while True:
    i = t.find("{", i)
    if i < 0: sys.exit(1)
    try: o, _ = d.raw_decode(t, i)
    except ValueError: i += 1; continue
    if isinstance(o, dict) and all(k in o for k in ("lens", "rows", "summary")): sys.exit(0)
    i += 1' || deny "reviewer report needs one valid JSON object with the keys lens, rows and summary"
    return 0
  fi
  for k in lens summary; do
    printf '%s' "$msg" | grep -Eq "\"$k\"[[:space:]]*:[[:space:]]*\"" || deny "reviewer report lacks the \"$k\" key (valid JSON object with lens, rows, summary)"
  done
  printf '%s' "$msg" | grep -Eq '"rows"[[:space:]]*:[[:space:]]*\[' || deny "reviewer report lacks the \"rows\" array (valid JSON object with lens, rows, summary)"
  [ "$(printf '%s' "$msg" | tr -cd '{' | wc -c)" = "$(printf '%s' "$msg" | tr -cd '}' | wc -c)" ] &&
  [ "$(printf '%s' "$msg" | tr -cd '[' | wc -c)" = "$(printf '%s' "$msg" | tr -cd ']' | wc -c)" ] ||
    deny "reviewer report is not valid JSON (unbalanced braces or brackets)"
}

"report_$mode"
exit 0
