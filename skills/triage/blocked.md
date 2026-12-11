# Clean up {{STAGE_BLOCKED}}

The {{STAGE_BLOCKED}} stage holds only tickets with an open blocker (an unresolved "depends on"). A ticket
whose blockers are all done can be done now. It goes to {{STAGE_IN_PROGRESS}} when it has an open PR of the user
or the QA bot, else to {{STAGE_TODO}}. A ticket with no "depends on" link also goes to {{STAGE_TODO}}. Running
the mode is the approval of the user for the {{STAGE_FIELD}} changes. Do not ask.

1. `search_issues`: `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_BLOCKED}}} #Unresolved sort by: created asc`,
   `customFieldsToReturn: []`, `limit` 20, all pages. Keep the sort, because a ticket that changes between two
   pages moves in the list. Remove duplicate keys. No ticket: say so and stop.
2. Links: `search_issues`
   `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_BLOCKED}}} #Unresolved has: {depends on} sort by: created asc`,
   all pages. A ticket of step 1 that is not in this list has no link: it moves.
3. For each ticket with a link: `search_issues`
   `{is required for}: <key> #Unresolved {{STAGE_FIELD}}: -{{{STAGE_TESTING}}}, -{{{STAGE_RELEASED}}}`,
   `customFieldsToReturn: ["{{STAGE_FIELD}}"]`. A result is an open blocker: the ticket stays in
   {{STAGE_BLOCKED}}. No result: all its blockers are done, so it moves. A blocker in {{STAGE_TESTING}} or
   {{STAGE_RELEASED}} is done: QA does not need to close it first.
4. In one call: `match-prs --repos all --authors me-bot <all keys that move>`. A draft counts as open.
   A PR of the app repository, or of a repository in `OTHER_PR_REPOS` (`<repository name>#<n>`),
   counts.
5. For each ticket that moves, one at a time:
   1. `wf take <run> --tickets <key>`. Exit code 3: do not move it. List it under **Not moved** as taken.
   2. `match-prs --repos all --authors me-bot <key>` again.
   3. `open_pr` is not `none`: `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_IN_PROGRESS}}"}`. Else `update_issue`
      `{"{{STAGE_FIELD}}": "{{STAGE_TODO}}"}`. No other field, no comment. If the call fails, do not try again.
   4. A ticket with a link: `search_issues` `{is required for}: <key>`,
      `customFieldsToReturn: ["{{STAGE_FIELD}}"]`, for the report.
   5. `wf release <run> --tickets <key>`.
6. Report:

```markdown
{{STAGE_BLOCKED}}: 12 tickets. Still blocked: 8. Moved to {{STAGE_IN_PROGRESS}}: 1. Moved to {{STAGE_TODO}}: 3.

**Still blocked**

| Ticket | Summary | Open blockers |
| --- | --- | --- |
| {{TICKET_PREFIX}}-3964 | … | {{TICKET_PREFIX}}-1651 ({{STAGE_TODO}}) |

**Moved to {{STAGE_IN_PROGRESS}}**

| Ticket | Summary | Blockers done | PR | Next |
| --- | --- | --- | --- | --- |
| {{TICKET_PREFIX}}-8934 | … | {{TICKET_PREFIX}}-1647 | #5665 | `/work {{TICKET_PREFIX}}-8934` |

**Moved to {{STAGE_TODO}}**

| Ticket | Summary | Blockers done | Next |
| --- | --- | --- | --- |
| {{TICKET_PREFIX}}-6301 | … | {{TICKET_PREFIX}}-6368 | `/work {{TICKET_PREFIX}}-6301` |
| {{TICKET_PREFIX}}-2752 | … | no link | `/work {{TICKET_PREFIX}}-2752` |
```

A failed move goes in a list **Not moved** with the error. Then `wf release <run>`.
