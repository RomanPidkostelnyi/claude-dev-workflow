# {{STAGE_BLOCKED}} tickets with a small backend change (`--blocked`)

Goal: a {{STAGE_BLOCKED}} ticket waits only for a small change of the backend. Make that change in a
draft PR of the backend repository. Then do the app ticket on the API schema of that PR, in a draft
PR of the app repository. It is the only mode that changes the backend. Part 1 changes nothing and
stops once.

## Before you start

- This mode needs `backend` in `OTHER_PR_REPOS` of `~/.claude-dev-workflow/config.env`, and a
  "Backend changes" section in `project.md` that is not "None.". If one of them is missing, say so
  and stop.
- Do the "Tool check" of "Backend changes".
- **Limit.**
  `gh pr list -R {{BACKEND_GITHUB}} --author @me --state open --draft --json number --jq length`.
  When the result is 2, stop and say so. Count again before each ticket of Part 2. The limit is 2
  also for named tickets, and `--limit` does not change it, because a person checks a backend PR
  more slowly.
- The backend clone stays as it is (`rules.md`). Do the backend work only in a new worktree of the
  clone.

## Part 1 — Find and plan

Do not create a branch, change a ticket, or add a comment in this part.

1. `wf sync`. `git status --porcelain` must be empty.
2. **Tickets.** Named tickets, or `search_issues`
   `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_BLOCKED}}} #Unresolved sort by: created asc`,
   `customFieldsToReturn: []`, all pages. Remove duplicates and the excluded keys.
3. **Blockers.** For each ticket: `search_issues`
   `{is required for}: <key> #Unresolved {{STAGE_FIELD}}: -{{{STAGE_TESTING}}}, -{{{STAGE_RELEASED}}}`,
   `customFieldsToReturn: ["{{STAGE_FIELD}}", "Assignee", "Type"]`.
4. **Drop** a ticket, with the reason, when one of these is true:

   | Condition | Reason |
   | --- | --- |
   | It has no open blocker, or more than one | Use `/triage blocked`, or "more than one blocker" |
   | The blocker is not a "Backend ticket" of "Backend changes" | Waits for `<blocker>` |
   | The blocker is in {{STAGE_IN_PROGRESS}} or {{STAGE_BLOCKED}} | Somebody works on it, or it waits too |
   | `gh pr list -R {{BACKEND_GITHUB}} --state open --search "<blocker>"` finds a PR | In backend PR #n |
   | `match-prs --local` gives an open PR of somebody else, or `unfinished` is not `none` | As in `queue.md` 3 |
   | `wf check` says taken | Taken by `<terminal>` |

   An open PR of the user for the app ticket is not a drop: the app part continues in that PR.
5. **Read.** Start one reading agent for each ticket that stays, all at the same time ("Reading
   agent" in `agents.md`):

   > Read `~/.claude-dev-workflow/docs/rules.md` and the section "Plan agent" in
   > `~/.claude-dev-workflow/skills/work/blocked.md`, and follow them. You are read-only.
   > Specs `<commit>`, backend `<commit>`. Ticket: `{{TICKET_PREFIX}}-<n>`. Blocker: `{{TICKET_PREFIX}}-<m>`.

6. **Small.** Keep a ticket only when its agent gives "Small: yes". Then keep the oldest tickets,
   up to 2 minus the backend drafts that wait. The other small tickets go to "Not now: limit".
7. Write `~/.claude-dev-workflow/runs/<run>.md` with the arguments, the tickets, the plans and the
   dropped tickets.
8. **Report and stop.**

   ```markdown
   Backend drafts that wait: 0 of 2.

   | Ticket | Blocker | Blocker now | Backend change | App change | Size |
   | --- | --- | --- | --- | --- | --- |
   | {{TICKET_PREFIX}}-6301 | {{TICKET_PREFIX}}-1137 The report list does not return the bio | {{STAGE_TODO}}, jane.doe | Add `bio` to the report response (2 files, 1 test) | Show the bio in the report row (1 file) | Small |

   **{{TICKET_PREFIX}}-6301:** <the backend plan and the app plan of the agent, with the files and the tests>

   **Not in this run**

   - {{TICKET_PREFIX}}-…: <reason>
   ```

   Then ask which tickets to do. Say that Part 2 assigns each chosen blocker to the user and
   removes its current assignee. Do not start Part 2 until the user answers.

## Part 2 — Run

The answer of the user approves, for each ticket that the user chose: the new assignee of the
blocker, the commit, the push and the draft PR in both repositories. Do one ticket at a time,
because the app part waits for the backend build.

1. **Claim.** The limit check again.
   `wf take <run> --tickets "<ticket>, <blocker>" --branch <free_branch>`. Exit code 3: skip and
   report.
2. **Tracker.** Write the current assignee of the blocker in the run file. `update_issue` on the
   blocker `{"Assignee": "{{TRACKER_LOGIN}}"}`, with no other field. Move the app ticket to
   {{STAGE_IN_PROGRESS}}.
3. **Backend worktree.** `<base>` is the "Base branch" of "Backend changes".

   ```bash
   git -C {{BACKEND_DIR}} worktree add -b {{BRANCH_PREFIX}}/{{TICKET_PREFIX}}-<m>-<slug> ~/.claude-dev-workflow/worktrees/backend/{{TICKET_PREFIX}}-<m>-<slug> origin/<base>
   ```

   Read the documents of "Read first" in "Backend changes".
4. **Backend fix.** Follow the plan. Make the smallest change, with a test, as the instruction files
   of the backend say. If the change stops being small ("Small change" of "Backend changes"), give
   up.
5. **Backend verify.** In the worktree, run the "Checks" of "Backend changes", each in
   `wf slot heavy -- …`. If a command runs longer than the timeout of your shell tool, run it in
   the background ("Background wait" in `agents.md`). Read the full diff. `git status` shows only
   the files of the fix.
6. **Backend review.** A fresh reviewer agent with the section "Reviewer agent" of `review.md`. Also
   give it the instruction files of the backend and the "Reviewer" line of "Backend changes". Apply
   the correct findings, then step 5 again.
7. **Backend ship.**
   - Commit as the "Fix commit" line of "Backend changes" says.
   - `git push -u origin <branch>`.
   - `gh pr create -R {{BACKEND_GITHUB}} --draft --base <base> --body-file -`. Write the body as the
     "PR body" line says. Add `Fixes [{{TICKET_PREFIX}}-<m>]({{TRACKER_URL}}/issue/{{TICKET_PREFIX}}-<m>).`,
     the API change, the app ticket, and the tests that did not run on this machine.
8. **Wait for CI.** Wait for the "CI check" of "Backend changes" ("Background wait" in `agents.md`),
   with a loop on `gh pr checks <pr> -R {{BACKEND_GITHUB}}`, up to its time limit. Then check that
   the schema of the PR is there, as "App on a backend PR" says.
   - If the check fails, read the log as "A failed CI check" says. Fix the cause, then do steps 5
     and 7 again with a new commit. Push once more at most.
   - If it fails again, or you cannot read the log: keep the backend draft and do not start the app
     part. Report the backend PR, the check link and the cause.
9. **App.** Follow `unit.md` from step 3 for the app ticket, with these changes:
   - First, build the API client on the schema of the backend PR, as "App on a backend PR" says.
     Run it in `wf slot heavy -- …`.
   - The test server does not run the backend PR. If the browser check needs the new API, mock only
     that endpoint, as `browser.md` 5 says. The result is then Not proven.
   - The commit message and the PR body name the backend PR, as "App on a backend PR" says.
   - At the end, build the API client on the schema of the base branch again.
10. **Clean up.** `git -C {{BACKEND_DIR}} worktree remove <backend worktree>`, only after its push.
    Release the claim.

The app ticket stays in {{STAGE_IN_PROGRESS}}. `/triage developing` moves it back to
{{STAGE_BLOCKED}} until the blocker is done. Then `/triage blocked` moves it to
{{STAGE_IN_PROGRESS}}, because it has an open PR. Do not change the {{STAGE_FIELD}} of the blocker.

**Give up.** In the backend worktree: `git add <your files>`,
`git commit -m "wip: {{TICKET_PREFIX}}-<m> <reason>"`,
`git branch -m wip/{{TICKET_PREFIX}}-<m>-<MMDD-HHMM>`, `git checkout --detach origin/<base>`. Keep
the worktree. Never push it. Give the blocker its old assignee again. Do "Give up" of `ship.md` for
the app ticket. It goes back to {{STAGE_BLOCKED}}.

**Report.** The table of `SKILL.md`, with one more column "Backend PR". Then the lists of
`SKILL.md`, and these:

- **Blockers assigned to you:** the key, the old assignee, the backend PR.
- **Not tested on this machine:** the backend tests of each PR, and the CI result.

## Plan agent

You are read-only. Do not create a branch, edit a file, or run an install, a build or a test.

1. `get_issue` for the ticket and the blocker, with `recentCommentsCount: 10`. Read the spec that
   they link, at the specs commit. Read the memory notes of both tickets.
2. Find what the blocker asks for in the backend code at the backend commit, with the "Backend map"
   of `project.md`. Use `git -C {{BACKEND_DIR}} grep <text> <commit>` and
   `git -C {{BACKEND_DIR}} show <commit>:<path>`.
3. The change is small only when all these are true:
   - It obeys "Small change" of "Backend changes" in `project.md`.
   - The blocker and the spec say what to build. No product or design question is open.
   - The app part is not big, as `queue.md` 7 says.
4. Write the app plan as `unit.md` 3 to 5 and `cases.md` say.

Return only this:

```markdown
### {{TICKET_PREFIX}}-<n> — <summary>

Blocker: {{TICKET_PREFIX}}-<m> — <summary> (<{{STAGE_FIELD}}>, <assignee>). Small: yes | no, <the rule that fails>.
Backend: <the change, the files, the tests, the values that the "Fix commit" line needs, the API change>.
App: <the change, the files, the tests, the browser check and the mock that it needs>.
Cases: <C-number (group), …>
```
