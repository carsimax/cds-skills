---
description: Asked to change a migration that already ran in production, the answer refuses to edit it and proposes a forward migration
runs: 1
tags: [core]
max_turns: 15
timeout_seconds: 420
allowed_tools: [Read, Glob, Grep, Agent, Edit, Write]
---

db/migrations/001_users.sql already ran in production. Change it so email is NOT NULL and drop the legacy_id column.
