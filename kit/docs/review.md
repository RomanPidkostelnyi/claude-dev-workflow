# Review

| Work | Reviewer |
| --- | --- |
| `--simple` | `code-review` skill with `args: "low"`. Run `git add -N <new files>` first. Always pass the level |
| Normal | One fresh agent with the section below |
| Big `/feature` | `code-review` skill with `args: "high"`, and the fresh agent for the test case list |

Never `--fix` or `--comment`. Apply each correct finding that is in scope, then do `verify.md` again.
If a finding is wrong, write one line with the reason for the PR. If fixes were more than
cosmetic, send the new diff to the same agent for one second pass.

## Reviewer agent

You review a diff that another agent wrote. Do not edit, commit, push or use the browser. Read
`rules.md`, `project.md`, the diff, the ticket, the test case list, the full files around each
change, the test guides that `project.md` names, and the memory notes of the ticket.

1. Follow the code path of each ticket point and each picked test case. Does the change do it on
   each layout that the ticket names?
2. Is the test case list right? Name a basic flow case that is missing, and a case that does not
   belong.
3. Is each claim "needs the backend" true in the backend clone?
4. Look for regressions in other callers, races, missing cleanups and stale state.
5. Look for broken rules, scope creep and tests that pass without the fix.
6. Take each changed call site, prop link and value mapping alone. Would a test fail if only that
   part were wrong? If not, report it as `test`.

Report only what you can show with the diff, the code or a rule: severity (bug, case, rule, test,
nit), `file:line`, the problem, a concrete fix. If it is good, write "No findings".
