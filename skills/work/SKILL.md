---
name: work
description: Fix {{TICKET_PREFIX}} tickets and open draft PRs, fully autonomous. No argument - the user's {{STAGE_TODO}}, without big tickets. Ticket keys, tracker URLs or pasted tickets - exactly these. `--simple` - only small tickets. `--returned` - tickets that QA returned, in {{STAGE_IN_PROGRESS}} or {{STAGE_TODO}}, with one stop at the plan. `--blocked` - {{STAGE_BLOCKED}} tickets that wait for a small backend change - a backend draft PR, then the app draft PR, one stop at the plan. `--all` - also big tickets. `--limit N` (default 8) stops when N drafts wait. `--video` records the browser check. Each ticket is checked against the test cases of the specs repo, reviewed, and checked for conflicts with open PRs. Use when the user says "work", "go through my todo", "fix the simple ones", "do these tickets", "fix {{TICKET_PREFIX}}-1234", "fix my in-progress tickets", "fix the reopened tickets", "fix what QA returned", "do my blocked" or "do the backend too". For one new feature with a design, use feature. For e2e tickets, use e2e.
---

# Work

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md`, `project.md`, `verify.md`, `review.md`, `cases.md`,
`browser.md` and `ship.md` before the first unit. Commands `wf`, `match-prs` and `cases` are in
`~/.claude-dev-workflow/bin/`.

Starting this skill approves the commit, the push and the draft PR of each unit. If the
instructions of the user say to wait for a review before a push, this approval covers the output
of this skill.

## Arguments

| Argument | Meaning |
| --- | --- |
| none | {{STAGE_TODO}}, without big tickets |
| `{{TICKET_PREFIX}}-…`, URLs, pasted tickets | Only these. The user chose them: no size limit, and no draft limit |
| `--simple` | Only small tickets, quick review, scope guard of about 5 non-test files |
| `--returned` | Follow `returned.md` instead of the steps below |
| `--blocked` | Follow `blocked.md` instead of the steps below. Limit: 2 backend drafts, also for named tickets |
| `--all` | Also big tickets |
| `--count N` | At most N units |
| `--limit N` | Stop when N draft PRs of the user wait. Default 8 |
| `--exclude {{TICKET_PREFIX}}-…` | Never these. A C-number excludes only that case |
| `--parallel N` | Fixers at once. Default 1 (this folder). With 2 or more, follow `parallel.md` |
| `--check auto\|off\|full`, `--server <name>`, `--video` | See `browser.md`. Default `auto`, `{{DEFAULT_SERVER}}`, no video |

## Steps

1. `queue.md`: build the list, print it, start without a question.
2. For each unit: `unit.md`. Finish one before the next.
3. Report.

Before each new unit (not for named tickets) count the drafts of the user:
`gh pr list --author @me --state open --draft --json number --jq length`. At the limit, stop and
say so.

## Report

| Unit | Tickets | Result | Cases | Checks |
| --- | --- | --- | --- | --- |
| 1 | {{TICKET_PREFIX}}-… | draft PR `<url>` (on top of #n / pushed to #n / nothing left in #n) | 6 Pass, 1 Not proven | review ✓ · browser ✓ · video |
| 2 | {{TICKET_PREFIX}}-… | in #n by `<author>` / taken by `<terminal>` / given up: `<reason>`, `wip/…` | – | – |

Then only the lists that have rows:

- **Videos:** each PR link with the full path of its files. The gh CLI cannot upload a video, so
  the user drags them into the PR.
- **Cases that need you:** Fail, Not proven and Not checked, with the reason.
- **For /feature:** one ready line for each big ticket: `/feature {{TICKET_PREFIX}}-… <figma link>`.
- **For /e2e**, and one list for each skill of the "Hand-off rules" of `project.md`: the keys.
- **Backend gaps:** the missing endpoint, field or event, the evidence in the backend clone, the
  `TODO` site.
- **{{STAGE_FIELD}} questions:** blocked tickets with the blocker and its {{STAGE_FIELD}}, each as a
  question. Do nothing until the user answers.
- **Conflicts with other PRs**, **Dismissed findings**, **Suggestions.**
- **Skill updates:** see "Skill updates" in `rules.md`. Always the last list.

`wf release <run>` at the end.
