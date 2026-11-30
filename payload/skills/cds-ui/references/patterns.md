# Interface patterns

Contents: 1 Purpose and content, 2 Browse and compare, 3 Hierarchy and feedback, 4 Adaptive states.

## 1. Purpose and content

Pick the first screen by the job, not by a favorite template.

| Job | Prioritize | Good outcome |
| --- | --- | --- |
| Decide between options | Comparable attributes side by side | A choice made without opening every item |
| Monitor status | Current state and what changed | Problems visible at a glance |
| Complete a task | The next action and its inputs | Few steps, no dead ends |
| Learn or read | Content, measure, navigation within it | Comfortable reading and findable sections |

Write copy that says what is true: real labels, real numbers, specific button verbs ("Save changes", not "Submit"). Placeholder claims and invented statistics erode trust.

## 2. Browse and compare

Choose the representation that exposes the property people use to choose.

| Need | Default | Why |
| --- | --- | --- |
| Scan many similar records | Table or dense list with sortable columns | Columns let the eye compare |
| Recognize by appearance | Grid of cards with an image | Visual identity drives the choice |
| Compare a few items | Side-by-side columns with aligned rows | Differences stand out |
| Find a known item | Search first, with filters | Typing beats scrolling |

For large sets, keep search, filters, sort and pagination state in the URL so back, reload and sharing work. Show the active filters and a one-click way to clear them.

## 3. Hierarchy and feedback

- Give each text role a job (page title, section heading, body, control label) and make roles visibly distinct with the existing type scale. When everything is bold and large, nothing leads; reserve the strongest emphasis for the current task.
- Group by proximity and alignment before adding borders or boxes.
- Use color for meaning (action, status) from the project's palette, and pair it with text or an icon so it survives color blindness.
- Acknowledge every action: pressed state immediately, progress for waits beyond about a second, a clear success or error message that says what to do next.

## 4. Adaptive states

| State | Show | Avoid |
| --- | --- | --- |
| Empty collection | What belongs here and a first action | Implying a search failed |
| No results | The active query and filters with a way to broaden | A blank panel |
| Loading | A placeholder shaped like the content | A spinner that moves the layout |
| Error | What happened and how to retry or recover | A raw error code alone |
| Partial or stale data | What is missing or old | Presenting it as complete |

Responsive behavior: plan the narrow layout first (single column, reachable controls, tap targets around 44 px), then add width where it helps. Every control works by keyboard with a visible focus ring; text and controls meet contrast guidance (4.5:1 for body text); motion respects `prefers-reduced-motion`.
