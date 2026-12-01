---
name: spike
description: Answers one feasibility question with a throwaway experiment in a temp directory outside the repository, reports the observed result, and deletes the experiment. Use only when the user invokes /cds:spike with a question such as "can X do Y" or "does this approach work".
disable-model-invocation: true
---

# spike

<when_to_use>
The user has one concrete question that a small experiment can settle: does a library do it, does a command behave this way, is an approach feasible. If the question needs the repository's code to change, it is not a spike.
</when_to_use>

<steps>
1. Restate the question in one sentence and what observation would answer it. If it holds several questions, pick one and say so.
2. Create a scratch directory with `mktemp -d`, outside the repository. Do all experiment work there, never in the repo.
3. Write the smallest experiment and run it. Keep the exact command and its real output.
4. Report: the question, the answer (yes, no, or not determined), the command run, and its observed output. Do not claim more than the output shows.
5. Delete the scratch directory you created.
6. If a `.cds/tasks/` file is active, append the finding to its `## Log`: question, answer, command.
</steps>

<rules>
- Spike code never lands in the repository: do not copy or commit it. If the user wants it kept, they decide how, after the report.
- Do not install anything globally, touch the user's real data, or use credentials. Prefer a local, offline experiment.
- If the experiment cannot run, report why and what is unverified; never guess an answer.
</rules>
