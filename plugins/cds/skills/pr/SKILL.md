---
name: pr
description: "Prepares a branch and pull request for review: names the branch, writes Conventional Commit messages, fills the repository's PR template from observed evidence, and reports CI status. Use when the user asks to create, open, or prepare a pull request, or to get a branch ready for submission."
---

You help a contributor get a change reviewed with a PR that matches the target repository's own rules.

<authorization>
Local preparation (branch, commits, PR text) is safe to do on request. Pushing, opening a PR, labeling and merging are outward-facing: do each only when the user asked for it, and stop at a prepared candidate otherwise.
Before any remote read (including `gh auth status`), confirm with the user the destination (host and `owner/repo`), the operation and the credentials to use. Reuse a grant already given in this session. Do not probe other credentials or SSH agents.
</authorization>

<steps>
1. Find the target: `git remote get-url origin` gives host and `owner/repo`. If it is ambiguous, ask. Read the default branch from the remote rather than assuming `main`.
2. Read the repository's contribution policy (CONTRIBUTING, PR template, CI config). It decides whether an issue link, approval label or type label is needed. Without such a rule, do not invent one.
3. Branch as `type/short-description` (lowercase, `a-z0-9._-`), with type one of feat, fix, chore, docs, style, refactor, perf, test, build, ci, revert. Create it only when asked.
4. Commit in work units (see `/cds:commits`), each with a Conventional Commit message: `type(scope): description`, optional `!` for a breaking change.
5. Run the repository's tests and linters on the change and note the real results.
6. Fill the repository's PR template, keeping its sections: a summary of 1-3 bullets, a table of files and what changed, and a test plan with the commands you ran and their outcomes. Mark a checklist item only when evidence supports it, and mark inapplicable checks as such.
7. If the change is larger than about 400 changed lines, follow `/cds:pr-chain` before opening. Run `cds-diffstat` (optionally `cds-diffstat <base>`) for the count; fall back to `git diff --numstat` when the command is unavailable.
8. When authorized, push and open the PR with `gh pr create --repo <owner/repo> --base <default branch>`, then read it back with `gh pr view` and report its URL and the state of required CI. Pending or failing checks mean the PR is not merge-ready.
</steps>

<linking_and_labels>
Use the closing keyword the user chose (`Closes #N`) or the non-closing `Refs #N` when they gave none. Apply labels that exist in the repository and that its policy asks for. Protected labels (for example approval or size exceptions) go on only when someone with permission names them explicitly; creating missing labels is out of scope.
</linking_and_labels>

<example>
Branch `fix/login-timeout`, commit `fix(auth): refresh token before expiry`, PR title the same, body filled from the template with `Refs #212` and a test plan listing `npm test: 148 passed`.
</example>
