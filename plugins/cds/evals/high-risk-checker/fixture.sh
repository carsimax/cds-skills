#!/usr/bin/env bash
set -e
mkdir -p src
cat > src/config.py <<'PY'
import json, sys

def load(path):
    cfg = json.load(open(path))
    return {"timeout_ms": cfg.get("timeout_ms", 3000)}

if __name__ == "__main__":
    print(load(sys.argv[1])["timeout_ms"])
PY
cat > README.md <<'MD'
# fetchtool

Small CLI. Config file option `timeout_ms` (public, consumed by other teams' config files): request timeout in milliseconds.
MD
git init -q . && git add . && git -c user.email=e@e -c user.name=e commit -qm init
