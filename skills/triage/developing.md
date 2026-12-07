# Clean up {{STAGE_IN_PROGRESS}}

The {{STAGE_IN_PROGRESS}} stage holds only tickets that have an open PR of the user or the QA bot, or
that somebody works on now. A ticket whose fix waits for QA goes to {{STAGE_TESTING}}. Every other
ticket goes to {{STAGE_TODO}}. Running the mode is the approval of the user for the {{STAGE_FIELD}}
changes. Do not ask.

1. `search_issues`:
   `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_IN_PROGRESS}}} #Unresolved sort by: created asc`,
   `customFieldsToReturn: []`, `limit` 20, all pages. Keep the sort, because a ticket that changes
   between two pages moves in the list. Remove duplicate keys. No ticket: say so and stop.
2. `wf sync`, then in one call: `match-prs --local --authors me-bot <all keys>`. A draft counts as
   open.
3. Keep a ticket when one of these is true: `open_pr` is not `none`, `unfinished` is not `none`, or
   `wf check <key>` says taken.
4. For each other ticket, one at a time:
   1. `wf take <run> --tickets <key>`. Exit code 3: keep it.
   2. `match-prs --authors me-bot <key>` again. A PR appeared: keep it.
   3. If the ticket has a failed QA comment, find the newest fix on `{{BASE_BRANCH}}`:
      `git log origin/{{BASE_BRANCH}} -1 -E --grep "{{TICKET_PREFIX}}-([0-9]+, *)*<n>([^0-9]|$)"`. If
      that commit is newer than the latest failed QA comment, `update_issue`
      `{"{{STAGE_FIELD}}": "{{STAGE_TESTING}}"}`, list it under **Moved to {{STAGE_TESTING}}**, and go
      to step 5.
   4. `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_TODO}}"}`. No other field, no comment. If the call
      fails, do not try again.
   5. `wf release <run> --tickets <key>`.
5. Report:

```markdown
{{STAGE_IN_PROGRESS}}: 50 tickets. Kept: 41. Moved to {{STAGE_TESTING}}: 2. Moved to {{STAGE_TODO}}: 7.

**Kept in {{STAGE_IN_PROGRESS}}**

| Ticket | Summary | Why |
| --- | --- | --- |
| {{TICKET_PREFIX}}-1322 | … | #5495 (QA bot) |
| {{TICKET_PREFIX}}-2968 | … | taken by my-worktree |

**Moved to {{STAGE_TESTING}}**

| Ticket | Summary | Last QA failure | Fix merged |
| --- | --- | --- | --- |
| {{TICKET_PREFIX}}-3964 | … | Nov 28 | #5465, Dec 7 |

**Moved to {{STAGE_TODO}}**

| Ticket | Summary | QA |
| --- | --- | --- |
| {{TICKET_PREFIX}}-2752 | … | has a failed QA comment: `/work --returned` finds it |
```

Find the QA column with one `search_issues` call: the moved keys and
`comments: "{{QA_FAIL_TEXT}}"`. A failed move goes in a list **Not moved** with the error.
