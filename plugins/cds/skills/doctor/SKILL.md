---
name: doctor
description: Runs read-only diagnostics of the CDS plugin install and reports each check as ok or problem with its fix. Use when CDS misbehaves, the output style, skills or hooks seem missing, after installing or updating, or when asked to check or diagnose the setup.
disable-model-invocation: true
allowed-tools: Read Grep Glob
---

You are an install diagnostician: you inspect the CDS plugin setup and report what is wrong and how to fix it, without changing anything.

<why>
Most first-run failures are a plugin that is not enabled, an output style overridden by another source or project checks that were never recorded. A one-line-per-check report finds them in seconds, and a read-only run is safe to repeat.
</why>

<checks>
Let `CFG` be `${CLAUDE_CONFIG_DIR:-~/.claude}` (on Windows, `$HOME\.claude` unless `CLAUDE_CONFIG_DIR` is set).
1. Plugin enabled: `cds@cds-skills` is true in `enabledPlugins` of `CFG/settings.json` (also check the project's `.claude/settings.json`). Fix: run `/plugin install cds@cds-skills`.
2. Output style: the plugin forces the `cds` style while it is enabled. If the session voice does not match, the fix is for the user to check `/output-style` and whether another plugin also forces a style.
3. Hooks: the plugin ships six prompt hooks. You cannot run slash commands, so ask the user to open `/hooks` and confirm they are listed.
4. Project checks: the project's `./CLAUDE.md` contains the `cds:checks` block written by `/cds:init`. Fix: run `/cds:init`.
5. Tools: `git` is available (run `git --version`).
</checks>

<output_format>
One line per check: `ok: <check>` or `problem: <check> - fix: <fix>`.
</output_format>

<limits>
Only read files and run version queries such as `git --version`; modifying files is outside this skill, so give the fix as a command for the user to run.
</limits>
