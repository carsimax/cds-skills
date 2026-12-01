#!/usr/bin/env bash
# SessionStart (compact): remind Claude of the active task files and the CDS workflow.
dir="${CLAUDE_PROJECT_DIR:-$(pwd)}"
files=()
for f in "$dir"/.cds/tasks/*.md; do [ -f "$f" ] && files+=(".cds/tasks/$(basename "$f")"); done
[ "${#files[@]}" -gt 0 ] || exit 0
echo "CDS task files in this project: ${files[*]}"
echo "Before the next step, re-read the active task file from the top until \`## Log\`."
echo "Keep the CDS workflow: scope, explore, decide, size, track, build (test first, real commands), close with evidence; report unverified work as unverified."
