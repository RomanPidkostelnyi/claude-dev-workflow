# {{STAGE_TODO}} report

Change nothing: no {{STAGE_FIELD}}, no assignee, no comment, no code.

1. Do steps 1 to 8 of `~/.claude-dev-workflow/skills/work/queue.md` with these changes: skip the clean-tree
   check, keep the big tickets in the report, and claim nothing. For more than 8 tickets, read them
   with reading agents (`agents.md`), one for each feature area.
2. Call `get_issue` on the tickets of each batch, to be sure that they really overlap and that none
   hides more work.
3. Report, with links, and leave out an empty list:

   - **Batches:** name, tickets, why they go together, effort, and the command
     `/work {{TICKET_PREFIX}}-… {{TICKET_PREFIX}}-…`.
   - **Quick single tickets:** `/work {{TICKET_PREFIX}}-…`.
   - **Big:** `/feature {{TICKET_PREFIX}}-…`.
   - **Returned by QA:** `/work --returned {{TICKET_PREFIX}}-…`.
   - **Waiting for QA:** merged, newer than the QA failure.
   - **In an open PR**, **taken by a terminal**, **unfinished branch** (with the folder).
   - **Blocked:** the blocker and its {{STAGE_FIELD}}, and the question "move to {{STAGE_BLOCKED}}?".
     Move it only after the user says yes, and only when a linked backend ticket exists.
   - **For /e2e**, and one list for each skill of the "Hand-off rules" of `project.md`.
   - **Everything else:** one compact list.
4. `wf list`: show which terminals work on what. Name ended claims and their unsaved work.
5. End with one question: which command to run.
