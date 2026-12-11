# Clean up {{STAGE_IN_PROGRESS}}

The {{STAGE_IN_PROGRESS}} stage holds only tickets that have an open PR of the user or the QA bot, or that
somebody works on now. A ticket with an open blocker (an unresolved "depends on") goes to {{STAGE_BLOCKED}},
also when it has an open PR. A ticket whose fix is merged and that QA did not return after the merge goes to
{{STAGE_TESTING}}. Every other ticket goes to {{STAGE_TODO}}. Running the mode is the approval of the user for
the {{STAGE_FIELD}} changes. Do not ask.

1. `search_issues`: `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_IN_PROGRESS}}} #Unresolved sort by: created asc`,
   `customFieldsToReturn: []`, `limit` 20, all pages. Keep the sort, because a ticket that changes between two
   pages moves in the list. Remove duplicate keys. No ticket: say so and stop.
2. `wf sync`, then in one call: `match-prs --local --repos all --authors me-bot <all keys>`. A draft
   counts as open. A PR of the app repository, or of a repository in `OTHER_PR_REPOS`
   (`<repository name>#<n>`), counts.
3. Open blockers: `search_issues`
   `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_IN_PROGRESS}}} #Unresolved has: {depends on}`, all pages. For
   each of these tickets: `search_issues`
   `{is required for}: <key> #Unresolved {{STAGE_FIELD}}: -{{{STAGE_TESTING}}}, -{{{STAGE_RELEASED}}}`,
   `customFieldsToReturn: ["{{STAGE_FIELD}}"]`. A result is an open blocker. No result: all its blockers are done.
   A blocker in {{STAGE_TESTING}} or {{STAGE_RELEASED}} is done: QA does not need to close it first.
4. Keep a ticket when `unfinished` is not `none`, or `wf check <key>` says taken. Also keep a ticket when
   `open_pr` is not `none` and it has no open blocker.
5. For each other ticket, one at a time:
   1. `wf take <run> --tickets <key>`. Exit code 3: keep it.
   2. If the ticket has an open blocker, `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_BLOCKED}}"}`, list it under
      **Moved to {{STAGE_BLOCKED}}**, and go to step 6.
   3. `match-prs --repos all --authors me-bot <key>` again. A PR appeared: keep it.
   4. Find the newest fix on `{{BASE_BRANCH}}`:
      `git log origin/{{BASE_BRANCH}} -1 -E --grep "{{TICKET_PREFIX}}-([0-9]+, *)*<n>([^0-9]|$)"`. If a fix exists
      and no failed QA comment is newer than it, `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_TESTING}}"}`, list it
      under **Moved to {{STAGE_TESTING}}**, and go to step 6. A ticket with no failed QA comment at all also goes
      to {{STAGE_TESTING}}.
   5. `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_TODO}}"}`. No other field, no comment. If the call fails, do
      not try again.
   6. `wf release <run> --tickets <key>`.
6. Report:

```markdown
{{STAGE_IN_PROGRESS}}: 50 tickets. Kept: 40. Moved to {{STAGE_BLOCKED}}: 1. Moved to {{STAGE_TESTING}}: 2. Moved to {{STAGE_TODO}}: 7.

**Kept in {{STAGE_IN_PROGRESS}}**

| Ticket | Summary | Why |
| --- | --- | --- |
| {{TICKET_PREFIX}}-1322 | … | #5495 (QA bot) |
| {{TICKET_PREFIX}}-2968 | … | taken by my-worktree |

**Moved to {{STAGE_BLOCKED}}**

| Ticket | Summary | Open blockers | PR |
| --- | --- | --- | --- |
| {{TICKET_PREFIX}}-1075 | … | {{TICKET_PREFIX}}-1211 ({{STAGE_TODO}}) | #5575 or none |

**Moved to {{STAGE_TESTING}}**

| Ticket | Summary | Last QA failure | Fix merged |
| --- | --- | --- | --- |
| {{TICKET_PREFIX}}-3964 | … | Nov 28 | #5465, Dec 7 |
| {{TICKET_PREFIX}}-4681 | … | none | #5532, Dec 3 |

**Moved to {{STAGE_TODO}}**

| Ticket | Summary | QA |
| --- | --- | --- |
| {{TICKET_PREFIX}}-2752 | … | has a failed QA comment: `/work --returned` finds it |
```

Find the QA column with one `search_issues` call: the moved keys and `comments: "{{QA_FAIL_TEXT}}"`. A failed
move goes in a list **Not moved** with the error.
