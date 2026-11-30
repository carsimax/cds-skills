# Checks and verification

Applies after any change. Proof comes from running things and reading the output, not from the author's confidence.

<tiers>
| Change | Verification |
|---|---|
| docs and passive text | the main session reads the result back |
| normal code | the builder runs the listed checks and reports each as `<command>: <result>`; the main session re-runs one of them before delivery |
| high-risk (see CLAUDE.md) | the above, plus one `cds-checker` run |

The checker gets the diff, the baseline commit, the requirements and the probe commands, not the builder's conclusions. Probes that mutate data run on a scratch copy. A checker's blockers get one correction round by the builder, then one re-check limited to those blockers; new findings do not reopen it. Still open after that: report the work as partial and name the decision needed.
</tiers>

<test_first>
When a runnable deterministic test exists for the behavior:
1. Red: write the test for the requested rule and watch it fail for the expected reason.
2. Green: make the smallest change that passes.
3. Keep-old-behavior: add one test proving each existing command or option your change touches still behaves as before.
4. Refactor while the tests stay green.
Tests assert every observable effect (exit code, output, stored data) through the public interface. Never skip, loosen or special-case a test to reach green; if the bar looks wrong, report it with evidence.
</test_first>

<scratch>
Agents keep temporary state in a fresh system temp directory outside the repository and report the paths they created. The main session removes those paths at the end and confirms `git status` shows no stray caches or scratch files.
</scratch>

<failures>
Failing tests unrelated to the change are reported as evidence, not hidden. After two real fix attempts on the same failure, stop and return the evidence and the diagnosed cause instead of trying again.
</failures>
