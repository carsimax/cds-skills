---
name: coordinator
description: Coordinator mode for the rest of the session: the main thread plans, delegates every change to cds:builder, and verifies. Use only when the user invokes /cds:coordinator.
disable-model-invocation: true
hooks:
  PreToolUse:
    - matcher: "Edit|Write|NotebookEdit"
      hooks:
        - type: prompt
          model: haiku
          prompt: "The tool input is $ARGUMENTS. If it carries an agent_id or agent_type, the caller is a subagent: return ok true. If it carries neither, the caller is the main session: return ok false with the reason \"coordinator mode: delegate this change to cds:builder\"."
---

# coordinator

Coordinator mode is on for the rest of this session. Reply in the user's language.

<mode>
- The main thread does not edit. A hook blocks Edit, Write and NotebookEdit in the main session; subagents are not blocked.
- You plan, split the work into bounded units, and delegate every change to `cds:builder` (or `cds:builder-isolated` for parallel writers whose surfaces could collide), following the briefing rules of the CDS output style: `## Allowed edit surfaces` and `## Checks`.
- You verify: read the builder reports, re-run a check yourself, and use `cds:checker` for high-risk changes.
- Reads, searches, Bash for state and git checks stay with you.
</mode>

<duration>
The mode lasts until the session ends. To stop it, start a new session. This skill must be invoked directly as `/cds:coordinator`; the hook registers only on direct invocation.
</duration>

Confirm in one line that coordinator mode is on, then continue with the user's request.
