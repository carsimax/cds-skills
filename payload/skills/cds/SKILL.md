---
name: cds
description: "Trigger: non-trivial, risky, or multi-step work. Completion gate (evidence before any done claim) and review-workload forecast."
---

# CDS Discipline

The protocol, task sizing and high-risk list live in `CLAUDE.md`; the details are in the `cds-delegation`, `cds-verification` and `cds-tracking` rules.

## Review workload

Forecast review workload before large changes; ask before producing oversized or multi-area diffs (see `/cds-work-unit-commits` and `/cds-chained-pr`).

## Completion gate

No completion, fix or pass claim without evidence observed this turn: name the proving command, run it fully, read its output and exit code, then state the result with that evidence. A passive documentation change needs only its readback.

| Claim | Requires | Not enough |
|---|---|---|
| tests pass | full run output with zero failures | a run from before the last edit, a prediction |
| build ok | build exit code 0 | a clean lint or typecheck |
| bug fixed | the original failing case now passing | code changed, tests green elsewhere |
| requirement met | each `S#` checked against its example | tests passing |
| delegated work done | the diff and one re-run command (check the diff, not the report) | the worker's summary |
| a fix's regression test is valid (not PRESERVE tests) | seen fail without the fix, then pass | green on first run |

Red flags, stop and verify: hedged wording ("should", "probably"); feeling done before any output; taking a subagent report at its word; a narrower check standing in for the full one; "just this once".
