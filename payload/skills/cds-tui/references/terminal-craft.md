# Terminal craft

Contents: hierarchy, space, color, IDE vocabulary, anti-patterns, verification, capture loop.

## Hierarchy
- One primary element per panel, 2-3 secondary, the rest muted.
- Labels dim, values normal, the one important value bright or accented.
- Align key/value pairs in a column.
- Group by proximity; add a separator only when proximity is not enough; add a box only when the region scrolls or is interactive on its own.
- Squint test: blurred, the order primary, secondary, groups still reads.

## Space and density
- Chrome that is always visible is dense (one row per fact); rarely used detail sits behind a key or expands.
- Vary rhythm: tight inside a group, one gap between groups.
- A panel's chrome is a header row plus content; extra padding rows must justify themselves.
- Truncate with `…` in fixed-width rails; wrap only prose.
- Collapse finished items to a summary row.

## Color
- Define roles: canvas, surfaces, text primary/secondary/muted, one accent hue, success/warning/error/info, border.
- Accent only for action, selection and live state.
- On a colored background use a darker shade of that hue for text, not gray.
- Pair color with a glyph or word so state survives without color.
- Design dark mode deliberately and check dim text contrast on tinted surfaces.

## IDE vocabulary
- Status bar: one fixed row, thin dividers, the most volatile data on the right.
- Side panel: one-row section headers (`▾ NAME  count`), collapsible, dense lists.
- Separate panes with a thin rule or tint, not framed boxes with gaps.
- Show key hints in the status bar or on focus, not in every header.
- Navigation is the command palette and slash commands; add no new affordances.

## Anti-patterns
- Boxes in boxes, or a card per small fact.
- Decorative colored side bars on every item.
- Blank rows as the main hierarchy tool.
- Text flush against a colored band with no inset cell.
- The same fact shown twice on a screen; labels repeated three times in a panel; words where a glyph is clear.
- Letter-spaced or ALL CAPS body text.
- Decorative animation; spinners only for real live work.
- Retro costume: fake function-key bars, ASCII banners, neon palettes.
- Colors outside the theme tokens; marketing words and aphorisms in status text.

## Verify
- Contrast of dim text on every surface.
- Each interactive row has default, hover, focus, selected, disabled and loading looks.
- Long values, empty states, 0 and 1000 items, narrow widths.
- No line exceeds its column budget (one overflowing line can break a side panel).
- Unchanged frames re-render nothing; style and width changes invalidate caches.

## Capture loop
Capture with the route the project already has (snapshot script, terminal recorder, or a manual PNG); install nothing for it. Read PNGs with an image-capable read tool.
- Sizes: wide 180x50, just under the main breakpoint (about 140 columns), narrow 80x24. Name files by size and step.
- Type nothing into a captured shell that inherits the user's permission mode, and remove scratch directories afterwards.
- Loop: capture before, write the critique or brief, edit, re-capture, compare point by point; stop after 3 rounds or when no P0 to P2 remains.
- For redesigns, draw directions in a mockup tool first, constrained to a monospace grid at the real column count with theme colors and glyphs; then match the implementation screenshot to the chosen mockup.
- Pair visual checks with the repo's render tests.
