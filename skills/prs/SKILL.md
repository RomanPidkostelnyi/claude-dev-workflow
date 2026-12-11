---
name: prs
description: Look after the user's open PRs in the app repository, and in the backend and specs repositories of OTHER_PR_REPOS. Default - resolve review comments, merge conflicts and failed builds on all open PRs (drafts get only conflicts and builds), reply, push and resolve threads, fully autonomous. `here` - the PR of the current branch, also in a worktree of another repository. PRs - only these (`5740`, or `<repository name>#<n>` such as `api#4066`). `--watch` - keep checking every 30 minutes without using tokens. `--test` - test PRs of the app repository in the local app and record videos, fix nothing. `--fix-tests` - fix what the videos found. Use when the user says "prs", "resolve comments", "resolve comments and push", "reply to the review", "resolve conflicts", "fix the build", "fix conflicts on my PRs", "merge {{BASE_BRANCH}} into my PRs", "watch my PRs", "test my open PRs", "record my PRs" or "fix what the tests found".
---

# PRs

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md` and `project.md` first. Commands `wf`, `watch-prs`,
`match-prs` and `cases` are in `~/.claude-dev-workflow/bin/`.

## Mode

| Arguments | Read and follow |
| --- | --- |
| none, PR numbers, `--fix-tests` | `resolve.md` |
| `here`, or "resolve comments / conflicts (and push)" typed on a PR branch | `here.md` |
| `--watch` | `watch.md`, then `resolve.md` for each wake-up |
| `--test` | `test.md` |

A PR of the app repository is named `5740`. A PR of a repository in `OTHER_PR_REPOS` of `config.env`
is named `<repository name>#<n>`, for example `api#4066`. `--test` and `--fix-tests` are only for
the app repository.

Other arguments: `--exclude 5305,5373,api#4066`, `--parallel N` (fixers at once, default 3),
`--server <name>` (for `--test`, default `{{DEFAULT_SERVER}}`).

Each mode ends its report with the **Skill updates** of `rules.md`. In `--watch`, add them to the
short table of a wake-up only when there is a new proposal.

## Approval

This skill runs fully autonomous. Starting it approves the commit, the merge of the base branch,
the push, the replies and the resolved threads on each selected PR. It does not approve uncommitted
changes of the user: `here.md` asks first. Never create or change a ticket, approve or dismiss a
review, or change the draft state.
