---
name: coordinator
description: "Coordinator mode for the rest of the session: the main thread plans, delegates every change to cds:builder, and verifies. Use only when the user invokes /cds:coordinator."
disable-model-invocation: true
hooks:
  PreToolUse:
    - matcher: "Edit|Write|NotebookEdit"
      hooks:
        - type: command
          continueOnBlock: true
          command: "\"${CLAUDE_PLUGIN_ROOT}/hooks/coordinator-guard.sh\" edit"
    - matcher: "Bash"
      hooks:
        - type: command
          continueOnBlock: true
          command: "\"${CLAUDE_PLUGIN_ROOT}/hooks/coordinator-guard.sh\" bash"
---

# coordinator

Coordinator mode is on for the rest of this session. Reply in the user's language.

<mode>
- The main thread does not edit. Two command hooks decide by the top-level `agent_id` of the tool input: present means a subagent (allowed), absent means the main thread (blocked). `agent_type` is ignored, so the rule also covers a main session started as `cds:orchestrator`. One hook covers Edit, Write and NotebookEdit; the other covers Bash and blocks commands that write or delete files (redirection to a file, `tee`, `sed -i`, `rm`, `mv`, `cp`, `git apply` and similar) or discard or rewrite working-tree state (`git reset --hard`, `git clean`, `git stash`, `git checkout` or `git switch` that changes branch or restores files, `git rebase`, interpreter one-liners that write files). File-descriptor redirects (`2>&1`, `>/dev/null`) pass, and so does capturing check output (tests, build, lint) into a log file with `| tee <file>` or `> <file>` when the target ends in `.log` or is under `/tmp/` or `$TMPDIR` (any other target is blocked); read-only and check commands and git status, diff, log, add and commit pass too.
- Blocking Edit, Write and NotebookEdit is deterministic (a script, no model). Bash write detection is a tested heuristic over the command text: it catches the listed cases, not every possible way to write a file. When a hook blocks you, keep going and delegate the change to `cds:builder`.
- You plan, split the work into bounded units, and delegate every change to `cds:builder` (or `cds:builder-isolated` for parallel writers whose surfaces could collide), following the briefing rules of the CDS output style: `## Allowed edit surfaces` and `## Checks`.
- You verify: read the builder reports, re-run a check yourself, and use `cds:checker` for high-risk changes.
- Reads, searches, Bash for state and git checks stay with you.
</mode>

<duration>
The mode lasts for the current session only. Resuming a session (`--continue`, `--resume`) drops it, so invoke `/cds:coordinator` again. To stop it, start a new session. This skill must be invoked directly as `/cds:coordinator`; the hooks register only on direct invocation. You can pass the task inline: `/cds:coordinator <task>`.
</duration>

Confirm in one line that coordinator mode is on, then continue. If the skill has arguments, treat them as the task to coordinate; otherwise continue with the user's request.
