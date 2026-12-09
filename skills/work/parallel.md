# More than one fixer (`--parallel N`, and always for `--returned`)

The main session claims, starts agents and ships nothing itself. Do not use the browser in the main
session while a verifier works.

1. Claim each unit before its fixer starts.
2. **Fixer:** a fresh agent in its own worktree (`agents.md`), named `Fix <unit>`:

   > Read `~/.claude-dev-workflow/docs/rules.md`, `project.md`, `cases.md`, `verify.md`, `ship.md`
   > and the section "Fixer agent" in `~/.claude-dev-workflow/skills/work/parallel.md`, and follow them. Unit:
   > `<name>`. Branch: `<branch>`. Lead: `{{TICKET_PREFIX}}-<n>`. Tickets, failures and plan:
   > `<text>`. Specs `<commit>`, backend `<commit>`. Notes from the user: `<notes or none>`.

   At most N at once. A unit keeps its place until its PR or give-up. Write each agent ID in the run
   file.
3. When a fixer reports `Ready for check`, start both, at the same time:
   - **Reviewer:** a fresh agent in this folder, with the section "Reviewer agent" in `review.md`. Give it the tickets,
     the failures, the test case list and the claimed results, not the reasons of the fixer.
   - **Verifier:** put the unit in the browser queue. One verifier at a time: a fresh agent in this
     folder, with `cases.md` and `browser.md`, and with the worktree, branch, commit, server, apps, run,
     recording on or off, and the Check steps. It edits nothing and returns one row for each case.
   If it reports `Needs login`, its runner stays up: ask the user, run `wf need`, then send a
   message to continue.
4. Send both results to the fixer ("Message an agent" in `agents.md`): "Check of `<unit>`. Your worktree is `<path>`.
   Review: `<findings>`. Browser: `<rows>`. Follow 'After the check'."
5. `Ready for recheck: …`: one more browser check for these rows only, then send the rows with
   "Follow 'Push and PR'". Never more than one recheck.
6. After the PR: write the URL, release the claim, and `git worktree remove --force <path>` after
   its push, as "Own worktree" in `agents.md` says. Keep the worktree of a given-up unit.

## Fixer agent

1. Your worktree is the path in the prompt, or else `pwd`. Run `cd <worktree>` and run everything
   there. `git checkout -b <branch> origin/{{BASE_BRANCH}}`.
   In a heavy slot, run the "Setup" commands of `project.md`. If they fail, stop and report.
2. Read the rules, the instruction file next to the code, the memory notes, and the earlier work:
   `git log origin/{{BASE_BRANCH}} -i --grep "{{TICKET_PREFIX}}-<n>"`, `git show`.
3. For each row with the class FE: confirm the cause. If it is not FE, change its result and give
   the evidence. Follow the plan. If the code shows that it is wrong, change it and say why.
4. A row whose cause matches a "Hand-off rule" of `project.md` is Hand-off: do not fix it. The main
   session runs it with the skill of that rule. Any other row that needs more than about 8 non-test
   files, a change in a "Risky area" of `project.md`, or a new screen is Too big. If no row is fixed,
   give up as `ship.md` says.
5. `verify.md`, then the conflict check of `ship.md` (the main session fetched; use `git fetch` only
   for `pull/<n>/head`, inside `wf slot fetch`). Commit. Do not push. Return:

   ```markdown
   Status: Ready for check | Given up: <reason>, <wip branch>
   Worktree: <path>. Branch: <branch>. Commit: <sha>. Base: <{{BASE_BRANCH}} or head>. Apps: <apps>
   | Ticket | Case | Result | Note |
   Plan changes: <changed Check steps and why, or none>
   Verification: <result>. Conflicts: <result>. Backend gaps: <rows or none>. Suggestions: <or none>
   ```

   Results: Fixed, Fails in browser, Backend, Other ticket, Decision, Too big, Hand-off, Not reproduced.

**After the check.** Apply each correct finding, and write one line for a wrong one. For a Fail,
find the cause and fix it. Not proven and Not checked need no change. Verify again,
`git commit --amend` (not pushed yet). If something that a user sees changed, return
`Ready for recheck: {{TICKET_PREFIX}}-…`, else continue.

**Push and PR.** A row that still fails becomes "Fails in browser". If it is a basic flow case that
this change broke, do not push: give up. Push and open the draft PR as `ship.md` says, with
`Part of` for a ticket that is not complete. Return the URL and the final rows.
