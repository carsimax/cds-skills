# Reviewer brief template

Fill the placeholders and send one copy per lens to `cds-reviewer`.

```
Lens: <risk | resilience | readability | reliability>

Intent of the change: <one or two sentences from the user's request or task file>

Change under review: <working tree vs HEAD | range A..B>
Diff command the reviewer cannot run, so the diff follows:
<diff text, or the list of changed files with line ranges if the diff is large>

Return the JSON defined in your instructions.
```

Because the reviewer has no shell, include the diff text (or changed paths so it can Read them). For large diffs, list paths and let it read them.
