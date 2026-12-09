# Returned tickets (`--returned`)

Goal: fix what QA returned with a small number of draft PRs, one for each group with the same
feature scope. Part 1 changes nothing and stops once. Part 2 runs in parallel and always records
video.

## Part 1 — Triage and plan

Do not create a branch, change a ticket, or add a comment in this part.

### 1.1 Find the tickets

Call the tracker MCP `search_issues`:

- Query: `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_IN_PROGRESS}}}, {{{STAGE_TODO}}} #Unresolved sort by: created asc`.
  `/triage developing` moves tickets to {{STAGE_TODO}}, so a returned ticket can be in both stages.
- In {{STAGE_TODO}}, keep only tickets that have a failed QA comment. Find them with the same query
  and `comments: "{{QA_FAIL_TEXT}}"`, and keep also the tickets where a person of QA reported a
  failure in the latest comments. Bugs in {{STAGE_TODO}} without a QA comment belong to `/work`,
  not here.
- `customFieldsToReturn`: `["Type", "{{STAGE_FIELD}}", "Priority", "{{FEATURE_FIELD}}"]`
- Use `offset` until `hasNextPage` is false.

Remove the excluded tickets. If the user named tickets, keep only those. If no ticket remains, say
so and stop.

### 1.2 Fetch once

`wf sync`. Agents use these commits and do not fetch.

### 1.3 Remove the tickets that this mode does not do

`match-prs --local <all keys>` in one call, and `wf check <key>` for each one.

| Condition | Result |
| --- | --- |
| Summary starts with `E2E tests for`, or `{{E2E_TAG}}` | Use `/e2e` |
| It matches a "Hand-off rule" of `project.md` | Use that skill |
| `open_pr` is not `none` | Fix it on the open PR |
| `unfinished` is not `none` | Work in progress in that branch |
| Taken | Another terminal works on it |

All other tickets go to 1.4.

### 1.4 Propose the groups

Use only the summary and the {{FEATURE_FIELD}}. Do not read the tickets in this step.

1. Start with one group for each {{FEATURE_FIELD}}. If the field is empty, use the tag in the
   summary (`[admin]`, `[search]` …). If there is no tag, use the app that the summary names.
2. Put a desktop ticket and the mobile web ticket of the same feature in the same group, for
   example "Search filters" and "[mobile web] Search filters".
3. If a group has more than 6 tickets, split it by sub-feature (one spec page for each: list, view,
   search, attachments …). Keep related sub-features together until each group has 6 tickets or
   fewer.
4. Do not merge two values of {{FEATURE_FIELD}}.
5. Give each group a short kebab-case name, for example `search-filters` or `settings-page`.

### 1.5 Read the tickets with triage agents

Start one triage agent for each group, all at the same time, so that they run in parallel. Each is
a reading agent (`agents.md`) in this folder, with this prompt:

> Read `~/.claude-dev-workflow/docs/rules.md` and `~/.claude-dev-workflow/skills/work/returned-agent.md`, and
> follow them. You are read-only. Specs `<commit>`, backend `<commit>`. Group: `<name>`. Tickets:
> `{{TICKET_PREFIX}}-…`, `{{TICKET_PREFIX}}-…`. Excluded scenarios: `<C-numbers, or none>`.

Do not read the tickets yourself. The verify comments of QA are long, and the agents keep them out
of the context of the orchestrator.

Each agent first finds out if QA really returned each ticket, and gives it one QA result:

| QA result         | Condition                                                                                        |
| ----------------- | ------------------------------------------------------------------------------------------------ |
| Returned          | The latest QA failure is newer than the last work of the user on the ticket. The agent gives the table and plan. |
| Not returned      | The last work of the user (a commit on `{{BASE_BRANCH}}`, a PR or a comment) is newer than the latest QA failure. |
| Returned too soon | QA verified on a web build that does not have the newest `{{BASE_BRANCH}}` commit of the ticket.  |

Remove the "Not returned" and "Returned too soon" tickets from the groups. If an agent says that a
ticket belongs to a different group, move the ticket. Put the `Hand-off` rows of a ticket in a unit of
their own. That unit follows the skill of its hand-off rule, not the plan of a group.

Then compare the FE rows of all groups. If rows of different groups have the same cause in the same
file, move them to one group. Two fixers that change the same code at the same time make two
conflicting PRs.

### 1.6 Complete the plans

The agents give a plan for each FE row: the change, the files, the test, and the steps of the
browser check. For each group:

1. Put the plan rows that change the same file next to each other, so that the fixer does them
   together.
2. Write the apps of the browser check: each app that the plan changes, plus each app where a
   symptom shows. Use the app names of the "Local apps" section of `project.md`.
3. Choose the server: `--server`, or else the server of most verify comments of the run. If the
   user gives no server, use that one. Use one server for the whole run, because the browser keeps
   one login for `localhost`.

### 1.7 Status file

Write `~/.claude-dev-workflow/runs/<run>.md` with the arguments, the server, the groups, the
tickets, the triage tables and the plans without changes, and the tickets that are not in this run.
Update the file after each step of Part 2. If the context was compacted, read the status file, this
file and `parallel.md` again before you continue.

### 1.8 Report and stop

Use this format:

```markdown
Server for the browser checks: `staging` (5 of 7 verify comments).
Recordings: `{{RECORDINGS_DIR}}/<branch name without {{BRANCH_PREFIX}}/>/`.

| Group | Tickets | FE | Backend | Other ticket | Decision | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| search-filters | {{TICKET_PREFIX}}-801, {{TICKET_PREFIX}}-1019 | 7 | 1 | 3 | 0 | Run |

**search-filters**, branch `{{BRANCH_PREFIX}}/{{TICKET_PREFIX}}-801-v2`, apps `search`

- {{TICKET_PREFIX}}-801 Search filters: C1720, C1721, C1723 (FE, M) a cleared filter stays in the
  URL; C1794 (Backend) no count for a hidden result; …

Plan:

1. C1720, C1721, C1723: remove the filter from the URL after Clear in `packages/search/…`. Test in
   `…/index.test.tsx`. Check: desktop, a member, open /search, set a filter, press Clear. The URL
   has no filter at once.
2. …

**Returned too soon** (proposed: comment and move to {{STAGE_TESTING}})

- {{TICKET_PREFIX}}-752: verify 2026-11-26 on staging, web 0.1.0-6609 (built 2026-11-26 23:30). The
  fix `abc1234` came to `{{BASE_BRANCH}}` on 2026-11-27 10:02. Comment: "…"

**Not in this run**

- {{TICKET_PREFIX}}-1095: not returned. Last work: PR #5470 on 2026-12-01. Last QA failure: 2026-11-20.
- {{TICKET_PREFIX}}-1236: use /e2e.
- {{TICKET_PREFIX}}-1596: open PR #5099.
```

The count columns count rows of the triage tables. Group verdict:

| Verdict        | Condition                                           |
| -------------- | --------------------------------------------------- |
| Run            | The group has one or more FE rows.                  |
| Backend only   | All failures need the backend.                      |
| Needs decision | The failures need a decision of the user or design. |
| Nothing to fix | No failure, or no QA result.                        |

Then ask in your reply:

- which tickets or scenarios to exclude;
- what to change in the groups or in the plans;
- which "Returned too soon" tickets to move to {{STAGE_TESTING}} with the proposed comment;
- the server, if `--server` was not given and the verify comments do not agree.

Do not use a multiple-choice question tool ("Questions to the user" in `agents.md`). Do not choose a default.
Do not start Part 2 until the user answers.

## Part 2 — Run

The answer of the user approves the commit, push and draft PR of each group that they did not
exclude, and the {{STAGE_TESTING}} moves that they name. Do not start a group with no FE row.

1. Apply the exclusions and changes of the user. Update the run file.
2. For each "Returned too soon" ticket that the user named: `add_issue_comment` with the proposed
   comment or the text of the user, then `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_TESTING}}"}`.
3. Check that the Playwright tool `browser_start_video` exists ("Tools that load late" in
   `agents.md`). If it is missing, tell the user to restart their tool with the Playwright option
   `--caps=devtools`, and ask if the run continues without video.
4. Lead of a group = the ticket with the most FE rows, desktop first. `wf sync`, then
   `match-prs --local` for the leads again: `free_branch` is the branch. Claim all tickets of the
   group together. Move them to {{STAGE_IN_PROGRESS}}.
5. Follow `parallel.md`. Default 3 fixers. The browser checks always record.

A ticket with one or more fixed rows stays in {{STAGE_IN_PROGRESS}}. A ticket with no fixed row goes
back to {{STAGE_TODO}}. No other {{STAGE_FIELD}} change. A tracker comment only when the user asked
for it in their answer.

Report: the table of `SKILL.md`, plus **Moved to {{STAGE_TESTING}}**, **Not returned**, **Not in this
run** and **Excluded**, plus for each group: fails in browser, other tickets, needs a decision (with
the memory note or spec text), too big.
