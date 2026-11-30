# Command playbooks

Contents: shape, document, distill, layout, quieter, typeset, colorize, bolder, harden, adapt, polish.

Each command works on one named target (a panel, a bar, a card type) and ends with `polish`.

## shape (plan before code)
Ask 2-3 questions per round: purpose, who uses it and how often, what success looks like; then content ranges, states and width limits. Output a brief with goal, users, content inventory with ranges, states, layout at each width, keyboard and mouse model, open questions. Write no code.

## document
Create `DESIGN.md` at the project root (or `design/DESIGN.md`); propose a diff when one exists. Include:
- Tokens as roles mapped to theme keys, not hex values: canvas, rail, text primary/secondary/muted, accent, status colors, border.
- Glyph family and spacing rules for cells.
- Per section, a short description with the exact value in parentheses, where it is used and why, plus 1-3 named rules.

## distill
One goal per panel. Remove repeated facts, redundant labels, and boxes that hold a single value. Collapse finished items to a summary row.

## layout
Group by proximity; separate panes with a thin rule or surface tint. Align key/value pairs in columns. Spend rows where frequency of use is highest.

## quieter
Lower competing emphasis: dim labels, keep one accent, remove decoration and animation that does not signal live work.

## typeset
Use weight and dim/normal contrast for roles; align columns; truncate with `…` in fixed-width rails and wrap only prose.

## colorize
Map roles to theme tokens only. Accent marks action, selection and live state. Pair every color-coded state with a glyph or word. Check dim text contrast on each surface.

## bolder
Where the screen is flat, make the one primary element per panel stand out (bright or accented) and keep the rest muted.

## harden
Test long paths and branch names, empty states, 0 and 1000 items, wide characters, narrow terminals. Confirm no line exceeds its column budget.

## adapt
Define behavior at each shipped width: which panels collapse, which move behind a key, what truncates. Verify at 180x50, about 140 columns and 80x24.

## polish
Final pass: alignment, consistent glyphs and terms, no leftover debug text, all interactive rows have default, hover, focus, selected, disabled and loading looks, render tests pass.
