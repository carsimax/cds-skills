---
paths:
  - "odd/**"
---

# cds tracking: the ODD feature document

Applies to the main session when you read or edit a file under `odd/`. Use it for large work (the resume test in Task Size fails). Small work and a requested task list alone need no document.

The document layout and delivery values are defined in `CLAUDE.md` (ODD protocol step 5). Optional sections (`## Delivery`, `## Risks`) go before `## Log`.

## Maintenance

- Use targeted edits; never rewrite the whole file to change a task line or add a log entry.
- A requirement change appends its verbatim Log entry, rewrites only the affected `S#`, and reopens only its linked task. Findings alone never expand scope; new business scope needs the user's approval.
- When a `done when` check fails, fix it before starting dependent tasks, or ask the human; never mark it done.
- Check off only observed outcomes; record failed, skipped or pending checks honestly.
- Obsolete tasks are marked `dropped` with the reason in the Log; a dropped task never satisfies its dependents. A task waiting on something outside the list is `blocked`, naming what unblocks it.
- Keep the visible task list in step with the document at every task transition, in the same turn. The file is canonical; the list is a projection.
- Merge worker results yourself; never replace the document with one worker's partial view. Workers read it until `## Log` and report which `S#` they covered.
- To resume, read the file, reconcile requirements, code and proof, then continue the next unfinished task.

## Delivery

Commit work units on the feature branch, about 400 authored changed lines each (planning heuristic only, never a gate; never split artificially or trim comments or tests to fit). A unit whose Risk line names a high-risk item gets its own commit. Record the commit that holds each task in the document. Forecast the branch total; if it passes about 400 lines and the user asks to publish, offer the delivery values (`chain`, `single-pr`; `single-pr` least recommended) and record slice boundaries. Use `/cds-work-unit-commits` and `/cds-chained-pr`. Push, pull request creation and merge stay the user's decisions.

## Research

For a named uncertainty, use `WebSearch`/`WebFetch` through a read-only `cds-explore` agent and prefer primary sources; attribute claims to URLs or code locations and separate facts from assumptions. If tools are unavailable, say so. Validate any premise whose failure would invalidate the approach before building.
