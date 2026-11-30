# Scored critique

Judge from a screenshot. Write the design assessment first, then collect measurable evidence (overflow, contrast, render counts), so the numbers do not bias your assessment.

## Health score

Score each heuristic 0 to 4 (0 broken, 2 workable, 4 excellent). Mark `n/a` and rescale to a total of 40 when one does not apply.

1. Visibility of status: live work, progress, mode, permissions shown.
2. Match with developer expectations: IDE and terminal conventions.
3. User control: collapse, scroll, escape, reversible view changes.
4. Consistency: glyphs, roles, section shapes, terms.
5. Error prevention and recovery: clear messages, safe defaults.
6. Recognition over recall: visible keys and labels.
7. Efficiency: density, shortcuts, few keystrokes for frequent actions.
8. Minimalism: every row earns its place.
9. Readability: contrast, alignment, hierarchy.
10. Resilience: narrow widths, long values, empty states.

## Severity

- P0 blocks use or hides data (overflow breaking a panel, unreadable contrast).
- P1 causes frequent confusion or wrong actions.
- P2 slows people down or looks inconsistent.
- P3 is polish.

## Report

Total score, top findings ordered by severity with the screen location and a concrete fix each, what works well, and what you could not verify.
