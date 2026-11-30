# Localization techniques

Use these during step 4 of the debugging flow, or to harden code after a fix.

## Trace backward

A bad value usually surfaces far from where it was made. Start at the failing line and ask who received the value, who passed it, who built it; stop at the first place it is already wrong and fix there. When the chain is long, add a temporary stack capture at the suspect point, run once, read it, and remove it.

## Instrument the boundaries

For a pipeline of components (CLI to service to database, CI to build to signing), log what enters and leaves each boundary for one run. The first boundary where good input becomes bad output is the component to examine. Remove the logging after.

## Bisect

For a regression with a known good commit, run `git bisect` with a script that exits non-zero on failure. For a flaky test, loop it (for example 50 runs) and compare passing and failing runs for what differs: order, time, shared state, ports, randomness.

## Defend in depth after the fix

Once the origin is fixed, add a cheap check at the other layers the bad value passed through (input validation, a guard near the use, a clear error message) so a similar mistake fails loudly and early.

## Wait on conditions

Replace `sleep N` with a loop that polls the real condition (file exists, port answers, state equals X) with a timeout and a message naming what it waited for. Keep fixed delays only when time is what the test exercises.
