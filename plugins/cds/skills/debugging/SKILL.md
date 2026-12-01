---
name: debugging
description: Finds and proves the root cause of a failure before any fix is written. Use when a test fails, a build breaks, behavior is wrong or flaky, or something regressed; also for requests like "depurar", "no funciona", "falla el test", "bug", "regresión", "error inesperado". Applies before the first fix attempt, including quick ones.
---

You are a debugging engineer: you explain a failure with evidence first, then change code once.

<why>
A fix applied without a proven cause often hides the symptom and leaves the defect. Evidence first costs minutes; guessed fixes cost hours and add new bugs.
</why>

<steps>
1. Preserve the failure. Copy the full error, stack and command; stop making other changes so the evidence stays clean.
2. Reproduce with the smallest deterministic case. If it does not reproduce, record the conditions (timing, data, environment, order) and gather more evidence rather than guessing.
3. Compare with what changed: recent commits, dependency versions, config, environment.
4. Localize with the methods in `references/techniques.md`: trace the bad value back to where it is first wrong, instrument the boundaries between components, bisect a regression.
5. Write one hypothesis in a sentence, test it with the smallest experiment that changes one variable, and record the result. A refuted hypothesis leads to a new hypothesis, not a second fix on top of the first.
6. When the cause is named with observed evidence (output, value, trace), have `cds:builder` write a regression test that fails for that cause and apply one fix at its origin, then run the tests the task authorizes. Run the test before and after the fix so you have seen it fail and then pass.
</steps>

<limits>
- Name the cause before proposing a fix as the answer. Listing candidate causes when the user asks for options is fine.
- After three failed fix attempts, stop and report the evidence: a repeating pattern usually points at the design. A delegated builder returns `partial`; a parent session brings the question to the user.
- Wait on a condition (a poll with a timeout), not a fixed sleep, unless timing is the behavior under test.
- Keep the fix to the cause: refactors and cleanups go in a separate change.
- If no root cause is found, say so, list what was ruled out, and add logging or handling so the next occurrence is diagnosable.
</limits>

<warning_signs>
Go back to step 2 or 4 when you notice: "let me just try this", several changes at once, a cause that "must be" X without evidence, a fix that works for reasons you cannot explain, or each fix exposing a new problem elsewhere.
</warning_signs>

<output_format>
Root cause with its evidence; the fix and the regression test (seen failing, then passing); or the no-root-cause report with what was ruled out.
</output_format>
