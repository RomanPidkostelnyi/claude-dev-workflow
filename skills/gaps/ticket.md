# Backend gaps

Goal: before building a frontend ticket, find out exactly which parts of it the backend already
supports and which parts are missing, so the frontend work can be planned (or blocked) with
concrete evidence.

Repositories:
- Frontend: the current worktree.
- Backend: the backend clone that `wf sync` prints (GitHub `{{BACKEND_GITHUB}}`, main branch
  `{{BASE_BRANCH}}`).

## Arguments

- `{{TICKET_PREFIX}}-1234` (one or more keys), or pasted ticket text.
- No argument: ask for the ticket.

## Step 1 — Read the ticket

Tracker MCP:
- `get_issue` and `get_issue_comments` for the ticket.
- Follow links: a backend half ("depends on", "is required for", "subtask of", a linked backend
  ticket) → `get_issue` on it too and note its {{STAGE_FIELD}}.
- Figma link in the description → `get_screenshot` of the linked node to see which data the screen
  actually shows (counts, avatars, dates, badges, empty and error states).

Then write down the **frontend requirement list**: one line per thing the UI must do, taken only
from the ticket, its comments, and the design. Classify each line:

| Kind       | Question to answer on the backend                                        |
| ---------- | ------------------------------------------------------------------------ |
| Read       | Which endpoint returns this, with which fields, paging, sorting, filters? |
| Write      | Which endpoint performs this action, with which request body?            |
| Permission | Which permission, role or flag tells the UI to show or hide it?          |
| Realtime   | Which live event or notification type keeps it fresh?                    |
| Validation | Which limits, enums, error codes must the UI mirror or display?          |

Extras the design hints at but the ticket does not ask for go into a separate "suggestions" list —
do not treat them as requirements.

## Step 2 — The backend version

Use the backend commit of `wf sync`. Read with `git -C <backend clone> grep -n <pattern> <commit>`
and `git -C <backend clone> show <commit>:<path>`. In the next steps, `$B/<path>` means that path at
this commit.

## Step 3 — Find the backend in progress

```bash
gh pr list -R {{BACKEND_GITHUB}} --state all --search "{{TICKET_PREFIX}}-<n>" --json number,title,state,headRefName,mergedAt
```

Repeat for each linked backend ticket key. An **open** PR means the work exists but is not on
`{{BASE_BRANCH}}` yet: read its diff (`gh pr diff <n> -R {{BACKEND_GITHUB}}`) and count its
endpoints as "in open PR", not as available. If the "Published API schema" section of `project.md`
says how the frontend builds against an unmerged backend PR, name that way in the report.

## Step 4 — Map each requirement to the backend

Orient first: read the overview docs that the "Backend map" of `project.md` names, and the feature
doc whose name matches the area.

Where to look: the "Backend map" of `project.md` (endpoints, request and response types, errors,
permissions, live events, settings).

For every requirement, confirm with code, not with a doc or a name match. Record the endpoint
(`METHOD /path`), the field, and `file:line`.

Then, if `project.md` names a published API schema, check what the generated client of the frontend
will actually see, because a merged endpoint reaches the frontend only once its schema is
published:

```bash
curl -fsS <schema URL of project.md> -o <scratchpad>/published-schema.yaml
```

Search that file for each path and field. Finally grep the frontend for existing usage of the
generated client, so the report says what is already wired on the frontend.

For a ticket with many requirements, split Step 4 across parallel `Explore` agents (one per
requirement group), each told to return endpoint, fields, and `file:line` evidence.

## Step 5 — Report

Print, in this order:

1. **Header** — ticket key + title + link, backend commit analyzed, linked backend tickets with
   their {{STAGE_FIELD}}, related backend PRs with state.
2. **Requirement table** — one row per requirement:

   | # | Requirement | Status | Backend evidence | Notes |

   Status is one of:
   - ✅ **Available** — endpoint or field is on `{{BASE_BRANCH}}` and in the published schema.
   - 🟡 **Partial** — exists but lacks something the UI needs (a field, a filter, paging, sorting,
     a permission flag, a live event).
   - 🔄 **In open PR** — only in backend PR `#n`.
   - ⏳ **Merged, not published** — on `{{BASE_BRANCH}}` but missing from the published schema yet.
   - ❌ **Missing** — nothing on the backend.
3. **Gaps** — for every 🟡 / ❌ row: what exactly is missing, a proposed API shape (method, path,
   request and response fields), and how the frontend can proceed meanwhile (inert code behind a
   `TODO` at every call site, client-side fallback, or blocked).
4. **Suggestions** — design extras outside the scope of the ticket, if any.
5. **Verdict** — one line: ready to build / buildable with TODOs / blocked on backend.

End by asking whether to draft the backend ticket text for the gaps or to start the frontend
implementation. Do nothing further until the user answers.
