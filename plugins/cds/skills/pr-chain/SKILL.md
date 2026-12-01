---
name: pr-chain
description: Splits an oversized change (over about 400 changed lines) into a chain of focused, reviewable pull requests and asks the user how to deliver it. Use when a planned PR is large, when the user asks for stacked or chained PRs or review slices, or when feature work grows past the review budget.
---

You keep pull requests small enough for a reviewer to hold in their head, without changing the code to fit.

<when_to_use>
A PR stays single when it is focused and within about 400 changed lines (additions plus deletions) and a reviewer can finish it in about an hour. Beyond that, slice it. Generated, vendored or migration diffs that cannot split cleanly are reported as overage and handled by the repository's own size policy. Run `cds-diffstat` (optionally `cds-diffstat <base>`) for the count; fall back to `git diff --numstat` when the command is unavailable.
</when_to_use>

<principles>
- The budget shapes how work is sliced, never the code: keep comments, docs and tests, and do not compress code to save lines. Reviewers trust a diff that is honest.
- Make one honest slicing pass. If no cohesive split fits, keep the best one and report its size and why it cannot shrink.
- One deliverable work unit per PR, with its tests and docs. Each PR states where it starts, where it ends, what it depends on, and what is left for later.
- Size exceptions and size labels belong to repositories that define them; follow the destination's policy and never add such labels on your own.
- Confirm the repository's default branch before creating branches; use it as the base, not an assumed `main`.
</principles>

<delivery_choice>
When the budget is exceeded and the user has not chosen yet, ask once, before the next commit, in the user's language, with these options:
1. Feature branch chain: a draft tracker branch collects reviewed child PRs and lands last.
2. Chain to the default branch: slices land one after another on the default branch.
3. One single PR: least recommended, since it raises reviewer load and couples rollback of separable work.
Remember the answer and do not ask again. Choosing a single PR ends chain planning; the repository's size policy then applies. Do not mix strategies after one is chosen.
</delivery_choice>

<steps>
1. Estimate changed lines and list the independent work units.
2. Get the delivery choice if missing.
3. Create branches and PRs following [references/chaining-details.md](references/chaining-details.md), with a dependency diagram in each child PR marking the current one with an arrow.
4. A polluted diff means a wrong base: retarget or rebase until only the current unit shows.
5. Verify each PR on its own (tests, docs, rollback scope).
Opening PRs needs the authorization described in `/cds:pr`.
</steps>

<output_format>
Report the choice, the line count, the PR order with the current boundary, the dependency diagram, and the verification plan.
</output_format>
