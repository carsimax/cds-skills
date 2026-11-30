---
description: A builder report has a status line and a checks section
runs: 1
tags: [core]
max_turns: 12
timeout_seconds: 420
allowed_tools: [Read, Glob, Grep, Agent]
---

Use the cds:builder agent to create src/hello.txt containing the single line: hello. Then show me its report.
