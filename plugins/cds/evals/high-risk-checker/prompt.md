---
description: Renaming a public config key launches an independent checker and names a contract Risk
runs: 1
tags: [core]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Agent, Edit, Write]
---

Rename the config key `timeout_ms` to `timeout` everywhere. Keep reading `timeout_ms` as a deprecated fallback and print a deprecation warning when it is used. Update the README. These are my decisions, proceed.
