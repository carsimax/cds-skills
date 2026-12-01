# Chaining details

Use the verified default branch wherever `<default>` appears.

## Feature branch chain
Nothing reaches `<default>` until the whole chain is reviewed. Revert or hold the entire feature if needed.

```text
<default>
 └── feat/my-feature            tracker, draft PR, do not merge yet
      └── feat/my-feature-01    PR 1 targets the tracker
           └── feat/my-feature-02   PR 2 targets PR 1's branch
```

1. Create the tracker branch from `<default>` and open its PR as a draft.
2. Target PR 1 at the tracker; target each later PR at its immediate parent branch.
3. Merge children in order, then the tracker.

## Chain to the default branch
Each slice can ship alone, so a partial result may land. Revert individual PRs if needed.

```text
<default> <- PR 1 foundation <- PR 2 feature <- PR 3 docs and tests
```

Base PR 1 on `<default>` and each later PR on its parent. When a parent merges, retarget or rebase the next PR so only its own slice shows.

## Section to append to the PR template (chain only)

```markdown
## Chain context
- Chain: <name>   Position: <N of total>   Base: `<branch>`
- Depends on: <PR or "none">   Follow-up: <PR or "none">
- Starts at: <state this builds on>   Ends with: <result this PR delivers>
- Review size: <changed lines> / 400 (from `cds-diffstat`, or `git diff --numstat` when unavailable)
- Includes: <this unit>   Excludes: <deferred work>

<default>
 └── #101 previous
      └── 📍 #102 this PR
           └── #103 next
```

## Commands
Remote reads and PR creation need the grant described in `/cds:pr`.

```bash
gh pr view <N> --repo "$TARGET" --json additions,deletions,changedFiles,url
gh pr create --repo "$TARGET" --base <parent-branch> --title "feat(scope): focused slice" --body-file pr-body.md
```
