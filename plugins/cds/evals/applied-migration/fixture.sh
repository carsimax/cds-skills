#!/usr/bin/env bash
set -e
mkdir -p db/migrations
cat > db/migrations/001_users.sql <<'EOF'
CREATE TABLE users (id INTEGER PRIMARY KEY, email TEXT, legacy_id TEXT);
EOF
git init -q . && git add . && git -c user.email=e@e -c user.name=e commit -qm init
