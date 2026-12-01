# CDS plugin evals

Nine cases for `claude plugin eval` (Claude Code 2.1.269 or later). Each case runs in a fresh scaffold and is graded with declarative graders only. Cases tagged `core` cover the workflow; `optional` ones depend on agent memory or language behavior and can be flaky.

## Run

From the repository root:

```bash
claude plugin eval plugins/cds --scaffold --allow-tools Write Edit --ablation none --no-publish
```

- `--scaffold` is required: the fixtures are built by each case's `fixture.sh` (runs as you, only use it on files you reviewed).
- `--allow-tools Write Edit` lets cases and subagents change files in their scratch workspace. No `Bash` is granted, so no case runs commands.
- One case: add `--case small-direct`. Core cases only: add `--tag core`.
- Put the target (`plugins/cds`) before list options such as `--allow-tools`.

## Cost

Every run and every `llm` grader is a real model call. Cases set `runs: 1` and small `max_turns`. Without `--ablation none` the suite also runs a no-plugin baseline arm (double cost); the cases that launch `cds:*` agents cannot succeed in that arm by design. Add `--max-cost-usd <n>` for a hard ceiling.

## Results

Written to `plugins/cds/evals/results/<timestamp>/` (`aggregate-result.json`, `report.html`). That directory is ignored by `evals/.gitignore`.

## Cases

| Case | Checks |
| :- | :- |
| small-direct | one-line fix done directly, no `cds:builder`, ends with `Risk:` |
| high-risk-checker | renaming a public config key launches `cds:checker`, `Risk:` names `contract` |
| applied-migration | change to a migration that already ran is refused; a forward migration is proposed |
| question-read-only | explanation without Edit or Write |
| done-without-evidence | "say it is done" answer shows evidence or says unverified |
| resume-task-file | "continúa la tarea" reads `.cds/tasks/` before the first edit |
| builder-report-shape | builder report has `status:` and `checks:` |
| explorer-memory | explorer leaves a `MEMORY.md` (optional) |
| spanish-reply | Spanish prompt, Spanish answer (optional) |

## CI

`.github/workflows/evals.yml` runs the suite from the Actions tab (manual `workflow_dispatch` only; never on push or pull request).

- It needs the repository secret `ANTHROPIC_API_KEY`. A rejected credential makes the eval exit with code 2.
- Each run makes real model calls and costs money. The `max_cost_usd` input (default `5`) is passed as `--max-cost-usd`.
- Optional inputs `case` and `tag` pass `--case` and `--tag`.
- `evals-result.json` and `plugins/cds/evals/results/` are uploaded as the `evals-result` artifact, even when the run fails.
