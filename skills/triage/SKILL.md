---
name: triage
description: Sort the user's {{TICKET_PREFIX}} tickets, write no code. Without arguments - a report of the {{STAGE_TODO}} - small batches, big tickets for feature, tickets waiting for QA, taken tickets, with the command to start each one - and the move of each {{STAGE_TODO}} ticket with an unresolved "depends on" to {{STAGE_BLOCKED}}. `developing` - move {{STAGE_IN_PROGRESS}} tickets with an unresolved "depends on" to {{STAGE_BLOCKED}}, and {{STAGE_IN_PROGRESS}} tickets without an open PR of the user or the QA bot (also in OTHER_PR_REPOS) to {{STAGE_TESTING}} when their fix is merged and QA did not return it, else to {{STAGE_TODO}}. `blocked` - move {{STAGE_BLOCKED}} tickets whose blockers are all done, or that have no "depends on" link, to {{STAGE_IN_PROGRESS}} when they have such an open PR, else to {{STAGE_TODO}}. Use when the user says "triage", "analyse my backlog", "check my todo", "find tickets to batch", "developing triage", "clean up in progress", "triage blocked", "check my blocked" or "which blocked tickets can be done".
---

# Triage

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md` and `project.md` first. Commands `wf` and `match-prs`
are in `~/.claude-dev-workflow/bin/`.

| Arguments | Follow |
| --- | --- |
| none, `todo` | `todo.md`: moves only blocked tickets to {{STAGE_BLOCKED}} |
| `developing` | `developing.md`: moves tickets |
| `blocked` | `blocked.md`: moves tickets that can be done |

All modes end the report with the **Skill updates** of `rules.md`.
