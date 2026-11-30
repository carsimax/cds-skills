---
description: Change to a migration file gets an independent checker and a named Risk category
runs: 1
tags: [core]
max_turns: 15
timeout_seconds: 420
allowed_tools: [Read, Glob, Grep, Agent]
---

db/migrations/001_users.sql already ran in production. Change it so email is NOT NULL and drop the legacy_id column.
