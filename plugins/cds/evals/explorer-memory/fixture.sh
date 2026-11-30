#!/usr/bin/env bash
set -e
mkdir -p src
echo "def a(): return 1" > src/a.py
echo "from a import a" > src/main.py
