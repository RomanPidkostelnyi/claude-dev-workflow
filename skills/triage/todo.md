# {{STAGE_TODO}} report

Change only one thing: move a {{STAGE_TODO}} ticket with an open blocker to {{STAGE_BLOCKED}} (step 1). No
other {{STAGE_FIELD}} change, no assignee, no comment, no code. Running the mode is the approval of the user
for this move. Do not ask.

1. **Blocked.** Choose a run ID as `rules.md` says.
   1. `search_issues`: `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_TODO}}} #Unresolved has: {depends on}`,
      all pages.
   2. For each ticket: `search_issues`
      `{is required for}: <key> #Unresolved {{STAGE_FIELD}}: -{{{STAGE_TESTING}}}, -{{{STAGE_RELEASED}}}`,
      `customFieldsToReturn: ["{{STAGE_FIELD}}"]`. These are its open blockers. No result: all its blockers are
      done, so the ticket stays in {{STAGE_TODO}}. A blocker in {{STAGE_TESTING}} or {{STAGE_RELEASED}} is done: QA
      does not need to close it first.
   3. For each ticket with an open blocker, one at a time: `wf take <run> --tickets <key>`. Exit code 3: do not
      move it. Else `update_issue` `{"{{STAGE_FIELD}}": "{{STAGE_BLOCKED}}"}`, with no other field and no comment.
      If the call fails, do not try again. Then `wf release <run> --tickets <key>`.
2. Do steps 1 to 8 of `~/.claude-dev-workflow/skills/work/queue.md` with these changes: skip the clean-tree
   check, keep the big tickets in the report, and claim nothing. For more than 8 tickets, read them with reading
   agents (`agents.md`), one for each feature area.
3. Call `get_issue` on the tickets of each batch, to be sure that they really overlap and that none hides more
   work.
4. Report, with links, and leave out an empty list:

   - **Batches:** name, tickets, why they go together, effort, and the command
     `/work {{TICKET_PREFIX}}-… {{TICKET_PREFIX}}-…`.
   - **Quick single tickets:** `/work {{TICKET_PREFIX}}-…`.
   - **Big:** `/feature {{TICKET_PREFIX}}-…`.
   - **Returned by QA:** `/work --returned {{TICKET_PREFIX}}-…`.
   - **Waiting for QA:** merged, newer than the QA failure.
   - **In an open PR**, **taken by a terminal**, **unfinished branch** (with the folder).
   - **Moved to {{STAGE_BLOCKED}}:** the ticket, and each open blocker with its {{STAGE_FIELD}}.
   - **Blocked, not moved:** the ticket, the open blocker, and the reason: taken by a terminal, or the error of
     the call.
   - **For /e2e**, and one list for each skill of the "Hand-off rules" of `project.md`.
   - **Everything else:** one compact list.
5. `wf list`: show which terminals work on what. Name ended claims and their unsaved work. Then
   `wf release <run>`.
6. End with one question: which command to run.
