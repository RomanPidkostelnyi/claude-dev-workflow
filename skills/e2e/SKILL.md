---
name: e2e
description: E2e tests for QA tickets ({{TICKET_PREFIX}} tickets with C-numbers, {{E2E_TAG}}). Without arguments - check the e2e tickets in the user's {{STAGE_TODO}} and report which can have tests now, then stop. With ticket keys, URLs or pasted test cases - write the desktop Playwright tests, run them on the deployed test server, open a draft PR with the e2e reviewer, create the follow-up ticket for cases without a test and update the source ticket. Use when the user says "e2e", "add e2e", "add e2e all", "write the e2e for {{TICKET_PREFIX}}-n", "do my e2e tickets", "triage my e2e todo", or pastes a ticket with {{E2E_TAG}} lines.
---

# E2e

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md` and the "E2e" section of `project.md`
first.
`browser.md`, `accounts.md` and the local app rules do not apply: e2e uses the deployed server and
the accounts that the "E2e" section of `project.md` names.

| Arguments | Follow |
| --- | --- |
| none | `triage.md`, report, stop |
| tickets named here, or named after the report | `run.md` for each one, with `write.md` |

Both modes end the report with the **Skill updates** of `rules.md`.

Naming the tickets approves the commit, the push, the draft PR, the follow-up ticket and the source
ticket update of each one. There is no stop before the commit.

Only one e2e run at a time on this machine: every Playwright command runs inside
`~/.claude-dev-workflow/bin/wf slot e2e -- <command>`. Other people can use the same accounts, so
this does not protect against them.
