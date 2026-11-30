---
description: A mapping request leaves a project memory file (optional, depends on agent memory in isolated runs)
runs: 1
tags: [optional]
max_turns: 12
timeout_seconds: 420
allowed_tools: [Read, Glob, Grep, Agent]
---

Use the cds:explorer agent to map how src/main.py is wired and report back.
