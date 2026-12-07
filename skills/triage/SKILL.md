---
name: triage
description: Sort the user's {{TICKET_PREFIX}} tickets, write no code. Without arguments - a read-only report of the {{STAGE_TODO}} - small batches, big tickets for feature, tickets waiting for QA, taken or blocked tickets, with the command to start each one. `developing` - also move {{STAGE_IN_PROGRESS}} tickets without an open PR of the user or the QA bot to {{STAGE_TODO}}. Use when the user says "triage", "analyse my backlog", "check my todo", "find tickets to batch", "developing triage", "triage my in-progress tickets", "clean up in progress" or "move tickets without a PR back to the todo".
---

# Triage

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md` and `project.md` first. Commands `wf` and `match-prs`
are in `~/.claude-dev-workflow/bin/`.

| Arguments | Follow |
| --- | --- |
| none, `todo` | `todo.md`: changes nothing |
| `developing` | `developing.md`: moves tickets |

Both modes end the report with the **Skill updates** of `rules.md`.
