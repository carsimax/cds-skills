#!/usr/bin/env bash
set -e
mkdir -p src
cat > src/util.py <<'EOF'
def chunk(items, size):
    return [items[i:i + size] for i in range(0, len(items), size)]
EOF
