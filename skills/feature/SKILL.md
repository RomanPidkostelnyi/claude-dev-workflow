---
name: feature
description: Build one feature from its {{TICKET_PREFIX}} ticket, spec and Figma design, check it against the test cases of the specs repo, review it, check it in the browser and open a draft PR. A big feature stops once at the plan; a small one does not stop. Arguments - {{TICKET_PREFIX}} keys, Figma links, `--plan` (always stop at the plan), `--video`, `--server`. Use when the user says "feature", "build this feature", "implement this ticket", "implement this design for {{TICKET_PREFIX}}-n", or pastes one feature ticket with a Figma link. For many tickets, use work.
---

# Feature

Read `~/.claude-dev-workflow/docs/rules.md`, `agents.md`, `project.md`, `verify.md`, `review.md`, `cases.md`,
`browser.md` and `ship.md` first. Commands `wf`, `match-prs` and `cases` are in
`~/.claude-dev-workflow/bin/`.

Starting this skill approves the commit, the push and the draft PR of this feature. It does not
approve a big plan.

## 1. Start

1. `git status --porcelain` is empty. `wf sync`. No ticket key: ask for it.
2. `match-prs --local <keys>` and `wf take <run> --tickets "<keys>" --branch <free_branch>`. If the
   ticket is taken or in an open PR, say where, and stop. If it is in a PR of the user, ask if the
   work continues there.
3. `get_issue` and all comments. Follow the links: backend half, mobile half, parent.
4. The spec: read the linked page at the specs commit, and each spec that it links for a rule of
   this feature.
5. Figma: get the design context and a screenshot of each linked node ("Figma" in `agents.md`). List the frames: desktop, tablet, phone, empty, loading, error.
6. If the spec and Figma disagree, do the spec and report it. If two specs disagree, ask.

## 2. Find what exists

Search by behaviour for screens, hooks, components and endpoints that do this already. For more
than one area, use reading agents (`agents.md`). Read the instruction file of each area
and the memory notes.

Check the backend clone for each thing that the screen reads or writes: endpoint, field,
permission, live event. Use the "Backend map" of `project.md`. Sort each one: available, in an open
backend PR, missing. For missing parts, the frontend is built and waits behind a `TODO`.

## 3. Test cases and size

"Find" and "Pick" in `cases.md`. Then decide the size.

**Big** when one is true: a new page or route, more than one app, more than about 8 non-test files,
an unclear spec, or `--plan`.

## 4. Plan

Write the plan in the run file: the behaviour in plain words, the files, what is reused, what waits
for the backend, the picked test cases and how each is proven, the risks, what is left out.

- **Small:** continue.
- **Big:** show the plan in the reply, run `wf need "Plan of <ticket> is ready"`, and stop. Ask only
  what the ticket, spec and Figma do not answer. Change nothing before the user answers. After the
  answer, do not stop again before the draft PR.

## 5. Build

1. Branch from `origin/{{BASE_BRANCH}}`. Move the tickets to {{STAGE_IN_PROGRESS}}.
2. Build in steps that each compile. After each step, mark the test cases.
3. Desktop and mobile web only as the ticket says. Follow the code rules of `project.md`.
4. All of it needs the backend, or a decision is missing in the middle: stop and ask, with the
   options.
5. A part that matches a "Hand-off rule" of `project.md` follows the skill of that rule.

## 6. Prove and ship

1. `verify.md`, then the conflict check in `ship.md`.
2. `review.md`: big features get the quick review at the high level and the fresh agent.
3. `cases.md` and `browser.md`. Compare each screen with its Figma frame in a screenshot. `--video`
   records.
4. `ship.md`. The PR has "How to test" steps for the user.
5. `wf release <run>`.

## Report

The PR link, the test case table, the videos with full paths, the backend gaps with `TODO` sites,
what differs from Figma and why, suggestions, and what was not tested. If nothing is missing from
the backend, say so. Last, the **Skill updates** of `rules.md`.
