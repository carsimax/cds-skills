# Briefing agents

Applies to the main session whenever it launches or continues an agent. An agent starts with no context, so the brief is everything it knows.

<brief>
Every brief states:
- objective: what to find or change, and why it matters
- output format: the shape of the reply, kept short (paths with line numbers, commands with observed results)
- tools and boundaries: what it may touch, what it must leave alone
- context by reference: file paths, the task file and requirement numbers, not pasted contents; verbatim quotes for user strings, errors and commands
- a note that codegraph tools, when available, come first for structural questions

Writers also get two sections:
- `## Allowed edit surfaces`: exact repository-relative paths, one per line, derived from what the change must touch; no repository root, no absolute paths
- `## Checks`: the exact commands to run, in the foreground, reported as `<command>: <observed result>`

Name existing helpers the writer must reuse for shared state, and the invariants they keep.
</brief>

<launching>
- Independent units launch together in one message so they run in parallel; dependent units wait.
- Give each writer its own disjoint surface; a shared file has one owner.
- Continue a finished agent with SendMessage instead of starting an equivalent one; fixes within its scope go to the same writer.
- Run an agent in the background when the result is not needed for the next step, then work on something else or end the turn until it reports.
- Agents never launch other agents and never run git writes; commits, pushes and merges stay with the main session.
</launching>

<questions>
Agents cannot ask the user. When one returns a blocking question, relay it with AskUserQuestion keeping every option and description intact, then send the answer back to the same agent. If the tool is unavailable, present the full question as text and wait.
When an agent asks to widen its edit surface, check ownership and overlap, then reply with the complete replacement list, or ask the user if the request is new scope.
</questions>
