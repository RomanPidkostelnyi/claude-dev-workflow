# PR gaps — backend and design handoff

Goal: after (or during) the frontend work on a ticket, give the user one human-readable list that
they can paste to the backend team without editing, plus a short list of missing design for the
designer. Every backend item says what is needed, why, and where the spec asks for it.

**Read-only.** Never edit code, commit, push, comment on a PR, change a tracker ticket, or write any
instruction file. The only output is the report in the reply (and a copy of it in a scratchpad
file). `wf sync` already fetched.

Repositories:
- Frontend: the current worktree.
- Backend: the backend clone that `wf sync` prints (GitHub `{{BACKEND_GITHUB}}`, branch
  `{{BASE_BRANCH}}`).
- Specs: the specs clone that `wf sync` prints (GitHub `{{SPECS_GITHUB}}`, branch `{{BASE_BRANCH}}`).

## Arguments

- A PR number (`4502`) or URL → that PR.
- A branch name → that branch against `origin/{{BASE_BRANCH}}`.
- A ticket key → find its PR with `gh pr list --search "{{TICKET_PREFIX}}-<n>" --state all`; if
  there is none, use the branch named `{{BRANCH_PREFIX}}/{{TICKET_PREFIX}}-<n>` if it exists.
- Nothing → the current branch, **including uncommitted and untracked files** (the user often asks
  for this before they commit).

## Step 1 — Get the change

- PR: `gh pr view <n> --json number,title,url,body,headRefName` and `gh pr diff <n>`.
- Branch: `git diff origin/{{BASE_BRANCH}}...<branch>`.
- Current branch: `git diff origin/{{BASE_BRANCH}}...HEAD`, plus `git diff HEAD` (uncommitted), plus
  the content of `git ls-files --others --exclude-standard` (new files).

Find the ticket key in the branch name, the PR title, or the PR body.

## Step 2 — Read the ticket, the spec and the design

- Tracker MCP: `get_issue` and `get_issue_comments` for the ticket. Follow linked tickets (a backend
  half, a "relates to" ticket that shares the design). Note their {{STAGE_FIELD}}.
- Spec: the ticket description links to `{{SPECS_GITHUB}}`. Read it from the local clone at the
  specs commit of `wf sync`, not from the working tree, because the clone is often behind:
  ```bash
  git -C <specs clone> show "<specs commit>:<path from the link, URL-decoded>"
  ```
  Also read the specs that the spec links to, because a gap is often required there.
- Figma: for each Figma link in the ticket, call `create_session`, then `get_metadata` on the
  linked node to list its frames by name, and `get_screenshot` only where a frame name does not
  tell what it shows.

## Step 3 — Collect the gap candidates from the change

Collect every place where the PR stops short:

- `TODO` lines that the change adds: `grep -nE '^\+.*TODO'` on the diff, and `grep -n TODO` in the
  new files. Record `file:line`.
- Rows that the change adds or edits in a "Not built" or "Blocked on" table of an instruction file.
- Inert code: hidden actions, flags that are always `false`, settings that are saved but that
  nothing reads, values that are hard-coded because the API has no field.
- A "backend gaps" or "not done" part of the PR body.
- Ticket comments that ask for behaviour the PR does not have.

## Step 4 — Sort each candidate

Put each candidate in exactly one group:

| Group             | Test                                                                                      |
| ----------------- | ----------------------------------------------------------------------------------------- |
| Backend gap       | The web app cannot do it because the backend has no endpoint, field, event, setting or rule. |
| Design gap        | The spec, the ticket or a ticket comment asks for a screen or a state, and Figma has no frame for it. |
| Frontend-only     | The web app can do it alone (a refactor, a follow-up, a mobile ticket). Not for this report. |

An item can be both a backend gap and a design gap (for example a failed-send state that needs a
design and a retry rule). Then list it in both sections, each with its own need.

## Step 5 — Check every backend gap against the backend

Do not send the backend team a request for something that already exists.

Use the backend commit of `wf sync`
(`git -C <backend clone> log -1 --format='%h %ci %s' <commit>`).

- Search it directly (`git -C <backend clone> grep -n <pattern> <commit>`,
  `git -C <backend clone> show <commit>:<path>`). Do not switch or pull the clone.
- Look where the "Backend map" of `project.md` says. A "Later" or "Out of scope" line in a backend
  spec is good evidence.
- Search open and merged backend PRs:
  `gh pr list -R {{BACKEND_GITHUB}} --state all --search "<keywords> OR {{TICKET_PREFIX}}-<n>" --json number,title,state,mergedAt`.

Result for each gap, one of:
- **Missing** — nothing on `{{BASE_BRANCH}}` and no PR. Keep it in the handoff.
- **In open PR #n** — keep it, and say that it waits for that PR.
- **Exists** — drop it from the handoff. Tell the user in the short note after the report, with the
  evidence, because the frontend TODO is then out of date.

For a PR with many gaps, check them in parallel `Explore` agents, one group each, and ask each agent
for the endpoint or field and the `file:line` evidence.

## Step 6 — Write the handoff

Write for a backend developer who has not seen the frontend code. Follow the writing rules of the
repository instruction files. If they have none, use these rules:
- One idea in each sentence, at most 25 words, active voice, simple present.
- No idioms and no contractions. Use one name for one thing.
- Use technical names (API paths, fields, setting keys) only as nouns.
- Do not write frontend file names in the backend items, except on the "Web app" line.

Quote the spec **word for word** and link to it on GitHub:
`https://github.com/{{SPECS_GITHUB}}/blob/{{BASE_BRANCH}}/<path, spaces as %20>`. Name the section
heading. If no spec sentence asks for the item, say where the request comes from (a ticket comment
with its author and date, or a Figma frame) instead of a quote.

A proposed API shape is a proposal: write "for example" before it.

### Format

Print the handoff inside one fenced `markdown` block, so that the user can copy the raw markdown
into the tracker or a chat. Also save the same text to `<scratchpad>/<ticket>-gaps.md` and give the
full path.

````markdown
## Backend gaps for <{{TICKET_PREFIX}}-n>: <ticket title>

<One or two sentences: what the frontend built, and that the items below are needed to finish it.>
Frontend PR: <link or "not opened yet">. Backend checked at <short hash>, <date>.

### 1. <What the user cannot do yet, in plain words>
- **Needed:** <the endpoint, field, event or setting. For example: `GET /rooms` returns `lastReadByOthersId` …>
- **Why:** <the user-facing behaviour that it unblocks>
- **Spec:** "<exact sentence>" ([<spec name> § <section>](<link>))
- **Backend today:** <what exists, or "nothing">. <evidence: backend file, spec line or PR>
- **Web app:** <what is built and waiting, and where the TODO is>

### 2. …

## Design gaps for <{{TICKET_PREFIX}}-n>

- **<Screen or state>:** <what is missing in Figma>. Source: "<exact sentence>" ([<spec name> § <section>](<link>)). Built meanwhile: <what the web app shows now, or "nothing">.
````

Order the backend items by how much of the ticket they block, the largest first. If a section has
no items, write "None." under its heading.

## Step 7 — Note for the user (outside the paste block)

After the block, add at most five short lines, only for the user:
- the path of the saved file;
- candidates that you dropped because the backend already has them (with evidence), as their TODOs
  are out of date;
- frontend-only TODOs that you left out, as a count with one example;
- anything that you could not check (no spec link, no Figma access, backend PR not readable).

Do nothing else until the user answers.
