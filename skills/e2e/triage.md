# E2e triage

## Part 1 — Triage

Do not create a branch, change a ticket, or add a comment in this part.

### 1.1 Find the tickets

Call the tracker MCP `search_issues`:

- Query: `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_TODO}}} #Unresolved {{E2E_TAG}}`
- `customFieldsToReturn`: `["Type", "{{STAGE_FIELD}}", "Priority", "{{FEATURE_FIELD}}"]`
- Use `offset` until `hasNextPage` is false.

Do not use `tag: {{E2E_TAG}}` in the query. The follow-up tickets of `/e2e` can miss this tag
(`write.md` Step 9, item 4), but they have the `{{E2E_TAG}}:` lines.

If the search finds no ticket, say so and stop.

### 1.2 Check the test server

A broken server makes every test fail, and the failure looks like a bug in the spec. Run the "Server
check" of the "E2e" section of `project.md`: first the command that reads the builds without a
login, then the smoke tests. Run the smoke tests only when the first command prints the builds.

| Result                                                        | Cause                                            | Action |
| ------------------------------------------------------------- | ------------------------------------------------ | ------ |
| The build command prints nothing                              | The server does not serve the web pages, for example during a deploy. | Do not run the tests. No ticket can have a green run now. Say this in the report, and tell the user to run the skill again later. |
| The smoke tests pass                                          | The server is ready.                             | Continue. |
| The login fails                                               | The server rejects the e2e login.                | Do not try the login again, and do not try other accounts. No ticket can have a green run until the user gives valid credentials. Say this in the report. |
| A page or an embedded app does not render                     | The deployed web build and the backend disagree. | Read the memory notes about the test server. Check that they are still true. No ticket can have a green run now. Say this in the report. |
| A smoke test fails after it created data                      | The test left data on the server.                | Delete only that data. |

If the check fails, continue with 1.3, because 1.3 does not use the server. Put the problem at the
top of the report.

### 1.3 Check each ticket

Do these checks for each ticket, and give each test case one result.

1. **Read the ticket.** Call `get_issue`. If the ticket has more comments than the response shows,
   also call `get_issue_comments`. Take the IDs as `write.md` Step 1 says.

2. **Look for existing work.** `match-prs --local <all keys>` in one call, and `wf check <key>`. If
   there is an open PR, an unfinished branch or a claim, the verdict is "In progress". Do not do the
   other checks for this ticket.

3. **Check the IDs.** Run this command from the worktree, after `wf sync`. Each line of the output
   has the ID, the status (`candidate`, `no-candidate`, or `not-on-{{BASE_BRANCH}}`), the existing
   test on `origin/{{BASE_BRANCH}}`, and the YAML file.

   ```bash
   bash ~/.claude-dev-workflow/skills/e2e/check-ids.sh C101443 C101444
   ```

4. **Check the linked tickets.** Call `search_issues` with the query `links: {{TICKET_PREFIX}}-<n>`
   and `customFieldsToReturn` `["{{STAGE_FIELD}}", "Assignee"]`. Read each unresolved ticket. A
   linked ticket blocks a test case only if its text covers that test case. An open parent ticket
   alone does not block a test case, because the QA bot often links the feature ticket as the
   parent.

5. **Check that the feature exists.** Do these steps:

   - Read the spec page: `git -C <specs clone> show "origin/{{BASE_BRANCH}}:<folder>/<name>.md"`.
   - Search the code with `git grep <text> origin/{{BASE_BRANCH}} -- {{SOURCE_DIRS}}`. The local tree
     can be old, so use `origin/{{BASE_BRANCH}}`. Look for hidden actions, inert code, and `TODO`
     markers.
   - Compare the merge time of the feature with the build time from 1.2. The tests run on the
     deployed build, so code that merged after this build is not on the server yet.
   - Read the memory notes of the feature. A note shows one day, so confirm it in the code.
   - If the gap is in the backend, read the backend clone.

Do not open a browser in this part. The results come from the source code only, and the report must
say this. Part 2 checks each test case in the real app.

| Test case result       | Condition                                                                               |
| ---------------------- | --------------------------------------------------------------------------------------- |
| Can have a test        | The status is `candidate`, `test=none`, the feature exists, and no open ticket blocks it. |
| Has a test             | The output shows a test file. Do not write a second test.                               |
| Cannot have a test now | The status is `candidate`, but the feature, the backend, the deployed build, or the server is not ready. |
| Rejected               | The status is `no-candidate` or `not-on-{{BASE_BRANCH}}`, or the scenario has no ID.     |

| Ticket verdict | Condition                                                                   |
| -------------- | --------------------------------------------------------------------------- |
| Ready          | All test cases can have a test.                                             |
| Partial        | Some test cases can have a test. The other test cases go to a follow-up ticket. |
| Not now        | No test case can have a test.                                               |
| In progress    | A branch or a PR exists.                                                    |

### 1.4 Report and stop

Use this format. Put the verdicts in the order of the table above.

```markdown
**Test server:** <ready, or the problem>. Web build <build>, backend build <build>, checked at
<time> UTC.

| Ticket | Feature | Can have a test | Cannot | Rejected | Has a test | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| [{{TICKET_PREFIX}}-1011](<link>) | Alerts | 1 of 1 | 0 | 0 | 0 | Ready |

**{{TICKET_PREFIX}}-941**

- C103832, C103833: <the reason in plain words>. Waits for {{TICKET_PREFIX}}-844 ({{STAGE_TESTING}}, qa.person).

These results come from the source code only.
```

Then ask which tickets to do, and stop. Ask in your reply, not with a multiple-choice question tool
("Questions to the user" in `~/.claude-dev-workflow/docs/agents.md`). Do not choose a default. Do not start until the user answers.
