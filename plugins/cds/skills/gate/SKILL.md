---
name: gate
description: Gates completion claims behind observed evidence and forecasts review workload. Use before saying work is done, fixed, passing or ready, and before publishing a change for review.
---

# CDS completion gate

The workflow itself lives in the `cds` output style; this skill is the check you run before making a claim.

<completion_gate>
Before stating a result, find the claim in the table, gather the evidence it requires, and run it fresh in this session. Read the full output, including failures, before you speak.

| Claim | Required evidence | Not enough |
|---|---|---|
| tests pass | the test command's output showing zero failures | an earlier run, "should pass", a partial run |
| bug fixed | the original failing case now succeeds, plus a regression test that failed before the fix | the code looks right |
| build or lint is clean | the command's exit code and output | a different, narrower command |
| requirement met | each `R#` checked line by line against the behavior | the tests passing |
| feature or file delivered | three levels: exists (the path), substantive (not a stub, placeholder, TODO or empty body), wired (a grep or call site shows it is imported, called or registered where it is used); values shown to the user trace to a real data source, not a hardcoded fallback | the file existing, the agent's summary |
| agent finished the task | the diff and one re-run of its reported command | the agent's summary |
| ready to publish | clean `git status`, checks green, forecast below stated | the work feeling finished |

When evidence is missing, say what is unverified and what would verify it; do not round up to success.
</completion_gate>

<review_forecast>
Before opening or updating a PR, state the reviewer's workload in two lines: changed lines (tests and docs counted separately) and the areas a reviewer must read closely (shared helpers, contracts, risky paths). Past roughly 400 authored lines, offer the delivery options from the task file rules (`chain`, `single-pr`) and let the user choose. Run `cds-diffstat` (optionally `cds-diffstat <base>`) for the count; fall back to `git diff --numstat` when the command is unavailable.
</review_forecast>
