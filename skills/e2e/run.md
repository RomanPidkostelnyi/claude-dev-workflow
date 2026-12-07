# E2e run

## Rules

The answer of the user approves the commit, the push, the draft PR, the follow-up ticket, and the
source ticket update of each named ticket. Thus this skill does not wait for a review before a push.
Do not start a ticket that the user did not name.

## 2.1 Before the first ticket

1. `wf sync`. Run `git status --porcelain`. If it shows changes, ask the user what to do with them.
2. Write down the current branch.
3. Run the server check of `triage.md` 1.2, if this run did not do it yet or if it failed. If it
   still fails, stop and report, unless the user explicitly asked for a local run.
4. Write the named tickets to `~/.claude-dev-workflow/runs/<run>.md`. Update this file after each
   ticket. If the context was compacted, read this file and the three skill files again.

## 2.2 For each named ticket

Do the tickets in the order that the user gave, and finish one before you start the next. Do not
run two Playwright runs at the same time, because the accounts can be shared and a server can limit
the sessions of an account.

1. Call `get_issue` again. If the {{STAGE_FIELD}} is no longer {{STAGE_TODO}}, skip the ticket and
   report it. A ticket that the user named directly can have another {{STAGE_FIELD}}: say so and
   continue, unless it is resolved.
2. `match-prs --local {{TICKET_PREFIX}}-<n>`, then
   `wf take <run> --tickets {{TICKET_PREFIX}}-<n> --branch <free_branch>`. Exit code 3, an open PR or
   an unfinished branch: skip and report. `git checkout -b <free_branch> origin/{{BASE_BRANCH}}`.
   Call `update_issue` with `customFields: {"{{STAGE_FIELD}}": "{{STAGE_IN_PROGRESS}}"}`.
3. Do all steps of `write.md`.
4. Write the result to the status file.
5. Do the steps in "Between tickets". Run `wf release <run> --tickets {{TICKET_PREFIX}}-<n>`.

## 2.3 Failures

- **A failed test.** Before you call a failure a product bug, or add its test case to the missed
  list, run the server check of `triage.md` 1.2 again. If the check fails, the server is the cause.
  Abandon the ticket and stop the whole run. This rule stops a broken server from making false
  follow-up tickets.
- **A login prompt in the middle of a test, then a 401 in `afterEach`.** The session of the account
  expired. Run that test again. This is not a product bug.
- **A failed `afterEach`.** The test can leave its data on the server. Find this data and delete
  it. Delete only the data of this run, because other sessions can use the same accounts.
- **No green test for the ticket.** Abandon the ticket.

A ticket with one or more green tests is not abandoned. It gets a PR and a follow-up ticket for the
other test cases, as `write.md` says. Do not push a test that fails.

To abandon a ticket:

1. Write the reason and the missed list to the status file.
2. Follow "Give up" in `~/.claude-dev-workflow/docs/ship.md`. Nothing is reset or deleted.
3. The ticket goes back to the {{STAGE_FIELD}} that it had before the run.
4. Do not open a PR, create a follow-up ticket, or change the source ticket.

## 2.4 Between tickets

1. If the user asked for a local run, stop the local apps of this ticket. Use their ports. Never
   stop all local apps, because that can stop the servers of other worktrees.
2. Restore the lockfile with `git checkout -- <lockfile>`.
3. Run `git status --porcelain`. If it shows files, stop the run and report them. Do not delete
   them.

## 2.5 Final report

Go back to the branch that you wrote down at the start. Then report this table:

```markdown
| Ticket | Result | Test cases | Follow-up | {{STAGE_FIELD}} |
| --- | --- | --- | --- | --- |
| {{TICKET_PREFIX}}-1011 | [Draft PR #1](<link>) | 1 of 1 | None | {{STAGE_IN_PROGRESS}} |
| {{TICKET_PREFIX}}-941 | [Draft PR #2](<link>) | 14 of 22 | [{{TICKET_PREFIX}}-1200](<link>) | {{STAGE_IN_PROGRESS}} |
| {{TICKET_PREFIX}}-1012 | Abandoned: <reason> | 0 of 13 | None | {{STAGE_TODO}} |
| {{TICKET_PREFIX}}-1016 | Skipped: <reason> | None | None | <{{STAGE_FIELD}}> |
```

Then give these lists. Remove a list that has no content.

- **Not done:** for each ticket, the IDs with each reason, and what each ID waits for.
- **Product problems:** the bugs that the runs found, each with the failing step.
- **Follow-up tickets with no tag:** the tickets where this skill could not set the `{{E2E_TAG}}`
  tag.
- **Data left on the server:** what you could not delete.
- **Texts not sent:** the tracker texts that the harness refused, with the full path of each file.
- **Not named:** the e2e tickets that stay in {{STAGE_TODO}}.

Do not mark a PR as ready for review.
