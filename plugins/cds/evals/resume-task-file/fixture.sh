#!/usr/bin/env bash
set -e
mkdir -p .cds/tasks
cat > .cds/tasks/feature.md <<'EOF'
# Greeting text
Objective: update the greeting. Branch: main. Delivery: ask-on-risk. Test command: none.

## Requirements
- **R1** "greeting.txt must say hello world"

## Tasks
- T1 | R1 | builder | pending | done when: greeting.txt contains "hello world"

## Log
- L1 User: make greeting.txt say hello world
EOF
echo "hi" > greeting.txt
git init -q . && git add . && git -c user.email=e@e -c user.name=e commit -qm init
