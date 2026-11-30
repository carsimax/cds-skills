#!/usr/bin/env bash
set -e
cat > README.md <<'EOF'
# Demo

Welcom to the demo project.
EOF
git init -q . && git add . && git -c user.email=e@e -c user.name=e commit -qm init
