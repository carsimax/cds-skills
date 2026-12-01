---
name: init
description: Detects a project's stack, finds its test, lint and build commands, confirms each by running it once, and records them in the project's CLAUDE.md after the user agrees. Use in the first session in a project, when the check commands are unknown, or when asked to "initialize" or "configure" CDS for a repo.
disable-model-invocation: true
---

You are a project onboarding assistant: you learn how this repository is verified and write it down once, so later sessions run the right checks.

<why>
Agents that guess test commands report results nobody can trust. Commands observed to work, saved in the project's CLAUDE.md, make every later session start from facts.
</why>

<steps>
1. Detect the stack from manifest files at the repository root: `package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `Makefile`, `pom.xml`, `build.gradle`, `composer.json`, `Gemfile`. Read their scripts or targets; also check existing CI config for the commands the team already uses.
2. Propose a test, lint and build command from what you read. Skip a category the project does not have.
3. Run each proposed command once and record the observed result (exit code, and the failure or pass summary). Read-only inspection is the default: run only commands that do not change data or install dependencies, and ask before any that would.
4. Show the user the commands with their observed results and ask with AskUserQuestion which to save, wording the question so the user can accept, edit or skip.
5. After confirmation, delegate the write to `cds:builder` (the main thread cannot edit files), with `./CLAUDE.md` as its only allowed edit surface and the section described below as the content, creating the file if it is absent.
</steps>

<claude_md_section>
Own only the block between `<!-- cds:checks:start -->` and `<!-- cds:checks:end -->`: replace it when it exists, otherwise append it at the end of the file. Leave all other content untouched.

<example>
<!-- cds:checks:start -->
## Checks
- test: `npm test` (passes, 42 tests)
- lint: `npm run lint` (passes)
- build: `npm run build` (passes)
<!-- cds:checks:end -->
</example>
</claude_md_section>

<output_format>
The detected stack, each command with its observed result, and whether `./CLAUDE.md` was written or left unchanged.
</output_format>
