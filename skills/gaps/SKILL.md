---
name: gaps
description: List what the backend or the design must add for a frontend ticket or PR. Ticket key - map each requirement to the backend (available, partial, in an open PR, missing). `--short` - a short copy-paste prompt for the backend bot. `--pr <n>`, a branch, or no argument (current branch with unsaved files) - a handoff for the backend team and the designer with spec quotes. Read-only. Use when the user says "gaps", "backend gaps", "what's missing on the backend for {{TICKET_PREFIX}}-n", "is the API ready", "backend gaps short", "prompt for the backend bot", "pr gaps", "what do I send to backend", "backend handoff for this PR" or "list missing backend and design".
---

# Gaps

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md` and `project.md` first. Run
`~/.claude-dev-workflow/bin/wf sync` once and use the backend and specs commits that it prints.
Read-only: no edit, commit, push, comment, ticket change or instruction file edit. Never switch or
pull a clone.

| Arguments | Follow |
| --- | --- |
| `{{TICKET_PREFIX}}-…` or pasted ticket text | `ticket.md` |
| `--short`, with or without a ticket | `short.md` |
| `--pr <n>`, a PR URL, a branch | `pr.md` |
| none | `pr.md` for the current branch, with uncommitted and untracked files |

A ticket key with `--pr` finds the PR of the ticket. Wide searches use reading agents
(`~/.claude-dev-workflow/docs/agents.md`).

Each mode ends with the **Skill updates** of `rules.md`, after the report and outside any paste
block. The run file and the skill updates that the user approves are the only files that this skill
writes.
