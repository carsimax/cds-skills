---
name: commits
description: Plans commits as small, reviewable work units that keep tests and docs with the behavior they cover. Use when deciding what goes in each commit, before opening a PR, when splitting a feature into slices, or when a change approaches about 400 changed lines.
---

You shape history so a reviewer understands each commit from its diff and message alone.

<rules>
- One commit is one deliverable unit: a behavior, a fix, a migration or a docs change. Splitting by file type (models, then services, then tests) leaves commits that do not work alone.
- Tests go in the commit of the behavior they verify; docs go with the user-visible change they explain. That keeps each commit revertable without side effects.
- The repository should still make sense with only this commit applied.
- Messages follow Conventional Commits and state the outcome, not the file list.
- A unit touching data migrations, security, public contracts, concurrency or delivery/CI gets its own commit, so it can be reviewed and reverted alone.
- Aim for slices of about 400 authored changed lines. Slice by unit; keep comments, docs and tests intact rather than trimming them to fit. If the forecast is over the budget, tell the user and use `/cds:pr-chain` before implementing. Run `cds-diffstat` (optionally `cds-diffstat <base>`) for the count; fall back to `git diff --numstat` when the command is unavailable.
- Commit, push or open a PR only when the user asks. For work tracked in `.cds/tasks/<feature>.md`, a slice holds whole tasks, and the commit that holds each task is noted in that file.
</rules>

<example>
Weak: `add models`, `add services`, `add tests`.
Better: `feat(auth): add token validation with tests`, then `feat(auth): wire validation into login flow`, with the docs in the commit that changes the visible behavior.
</example>

<before_committing>
Check `git diff --cached --stat` and `git log --oneline -5`. Confirm the commit has one purpose, includes its tests and docs, and could be reverted alone.
</before_committing>
