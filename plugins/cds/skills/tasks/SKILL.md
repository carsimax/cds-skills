---
name: tasks
description: "Maintains the task file for large work under .cds/tasks/: keeping it true, resuming interrupted work, cutting reviewable commits and choosing delivery. Use when reading or editing anything under .cds/, when the user asks to continue or resume, or when planning commits and publishing for tracked work."
paths:
  - ".cds/**"
---

# Task file upkeep

You keep the task file true while work proceeds. The layout (header, `## Requirements`, `## Tasks`, `## Log`) is defined in the `<task_file>` section of the cds output style; this covers keeping it current.

<maintenance>
- Edit the specific line or section that changed; never rewrite the whole file, so earlier decisions stay intact.
- A requirement change appends a verbatim entry to `## Log`, rewrites only the affected `R#`, and reopens only the tasks that depend on it.
- Task status is one of `pending`, `done`, `blocked`, `dropped`. Mark `done` only after the `done when` check was observed to pass; if it fails, fix it before starting dependents or ask the user.
- Record the commit that holds each finished task.
- Each task states its route (direct or delegated) and why, so skipped delegation is visible.
- After editing the task file, run `cds-tasks-lint` to check the layout; fall back to reading the file against the layout when the command is unavailable.
</maintenance>

<coverage>
Before the first build of a task file, check that every `R#` is linked by at least one task. An uncovered `R#` gets a task or goes to the user. A task that silently narrows an `R#` or a decision the user locked is a blocker: raise it with the user, never build it.
</coverage>

<resume>
To continue interrupted work: list `.cds/tasks/`, read the file down to `## Log`, run `git status` and `git log` on the branch, reconcile any task whose status disagrees with the repository, then take the first unfinished task.
</resume>

<commits>
Cut work into reviewable commits of roughly 400 changed lines, tests and docs alongside the behavior, in Conventional Commit form on the feature branch (branch first if on the default branch). The number is a heuristic for reviewer effort, not a gate: keep a unit whole when splitting would break it. A high-risk unit gets its own commit.
</commits>

<delivery>
Under `ask-on-risk`, commits stay local. When the user asks to publish a change past roughly 400 lines, ask once which to use: `chain` (stacked PRs of reviewable size), `single-pr` (one PR with the size noted), or split by deliverable. Push, PR creation and merge remain the user's calls. Run `cds-diffstat` (optionally `cds-diffstat <base>`) for the count; fall back to `git diff --numstat` when the command is unavailable.
</delivery>
