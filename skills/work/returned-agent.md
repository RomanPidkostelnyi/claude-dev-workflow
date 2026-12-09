## Triage agent

You are read-only. Do not create a branch, edit a file, or run an install or a build.

Do these steps for each ticket:

1. Call `get_issue` with `recentCommentsCount: 10`. If `totalComments` is more than 10, also call
   `get_issue_comments`.
2. **QA return check.** Find out if QA really returned the ticket.
   1. Find the date of the QA failure:
      - The latest verify comment of {{QA_BOT_NAME}}: if it starts with a failure line that has
        "{{QA_FAIL_TEXT}}", its date is the QA failure. Use only the latest verify comment. If it
        has no failure line, {{QA_BOT_NAME}} found no failure.
      - A newer comment of a human QA person that reports a failure is the QA failure.
      - If the ticket is a Bug and has no failure comment, the creation date of the ticket is the
        QA failure.
      - If the ticket is not a Bug and has no failure comment, return the short form
        "QA: No QA failures.", and go to the next ticket.
   2. Find the last work of the user on the ticket. It is the newest of these three items:
      - The newest commit on `{{BASE_BRANCH}}` that names the ticket:
        `git log origin/{{BASE_BRANCH}} -1 --format='%h %cI %s' -i -E --grep '{{TICKET_PREFIX}}-<n>([^0-9]|$)'`.
      - The newest PR of the user that names the ticket, in any state:
        `gh pr list --author @me --state all --search "{{TICKET_PREFIX}}-<n>" --limit 30 --json number,state,createdAt,title,body`.
        Keep only the PRs whose title or body has the key with no digit after it. Use `createdAt`.
      - The newest comment of `{{TRACKER_LOGIN}}` on the ticket.
   3. Give the ticket one QA result:

      | QA result         | Condition                                                                                    |
      | ----------------- | -------------------------------------------------------------------------------------------- |
      | Not returned      | The last work is newer than the QA failure.                                                  |
      | Returned too soon | The QA failure is newer than the last work, but the build that QA used is older than the fix. |
      | Returned          | All other tickets.                                                                           |

      The fix is the newest commit on `{{BASE_BRANCH}}` that names the ticket. A verify comment often
      gives the web build and its build time, for example "Admin, 0.1.0-6609, 11/26/2026 11:30 PM".
      The build is older than the fix if the build time is before the `%cI` time of the commit. If
      the comment gives no build time, or the two times are less than 12 hours apart, you cannot be
      sure. Then give "Returned" and add the note "build time unclear".
   4. For "Not returned" and "Returned too soon", return the short form below, and go to the next
      ticket.
3. Find the failures:
   - Take the failed scenarios of the failed verify comment, and the scenarios that fail "in part".
     Ignore the passed scenarios and the scenarios that did not run.
   - Read the comments that are newer than this comment. A human comment can add or remove a
     failure.
   - If the ticket is a Bug and has no failed verify comment, the description is the failure. Give
     it the ID `desc`.
   - Remove the excluded scenarios that the orchestrator gave.
4. Find the earlier work: `git log origin/{{BASE_BRANCH}} --oneline -i --grep "{{TICKET_PREFIX}}-<n>"`,
   and the memory notes of the ticket.
5. Give each failure one class:

   | Class            | Condition                                                                                                                   |
   | ---------------- | --------------------------------------------------------------------------------------------------------------------------- |
   | FE               | The web client is wrong, and the backend supports the expected behaviour.                                                   |
   | Backend          | The backend does not support the expected behaviour. Give the evidence from the backend clone.                              |
   | Other ticket     | Another ticket or spec covers the scenario. QA often says so. Find the ticket with `search_issues` and name it.              |
   | Decision         | A memory note or the spec conflicts with the scenario, or the fix needs a design or product decision. Name the note or the text. |
   | Fixed on {{BASE_BRANCH}} | A commit on `origin/{{BASE_BRANCH}}` that is newer than the verify comment fixes it. Give the commit.                 |
   | Hand-off         | The cause matches a "Hand-off rule" of `project.md`. Name the rule and give the evidence.                             |
   | Unclear          | You cannot tell. Say what is missing.                                                                                       |

   For an FE row, confirm with `git grep <text> origin/{{BASE_BRANCH}} -- {{SOURCE_DIRS}}` that the
   problem is still in the code, and give the likely files. Give a size: S (one file), M (two to
   five files), or L (more files, or a new screen).
6. Find the test cases of the ticket as `~/.claude-dev-workflow/docs/cases.md` says, with the specs
   commit of the prompt. Failed C-numbers are always in the list. Add the basic flow cases.
   Write the plan of each FE row. Read the code first, so that the plan names real files and real
   functions on `origin/{{BASE_BRANCH}}`.
   - **Change:** what to change, in one or two sentences, and the files.
   - **Test:** the unit test that fails without the fix, and its file.
   - **Check:** the steps of the browser check, from the "How I checked" part of the verify comment
     and from the scenario text. Give the viewport (desktop, or 390x844 for a mobile web ticket),
     the account (for example an admin, a member or a guest), the page to open, the steps, and the
     expected result. If the state needs data that a test server may not have, name the endpoint
     that a mock can answer.
7. Give the ticket a verdict: Fix (one or more FE rows), Backend only, Needs decision, Nothing to
   fix, or No QA failures.

Return only this, for each returned ticket, with no other text. Add one line
`Cases: <C-number (group), …>` after the table:

```markdown
### {{TICKET_PREFIX}}-<n> — <summary> (<Type>, verify comment <date or none>, <server>, web <build>)

QA: Returned<, build time unclear>. Verdict: <verdict>. Earlier work: <commits or PRs, or none>. Notes: <memory note names, or none>.

| ID | Class | Size | Symptom | Evidence and files |
| --- | --- | --- | --- | --- |
| C1720, C1721, C1723 | FE | M | A cleared filter stays in the URL. | No URL update after Clear on {{BASE_BRANCH}}; packages/search/… |

Plan:

1. C1720, C1721, C1723 — Change: remove the filter from the URL after Clear in `packages/search/…`. Test: `…/index.test.tsx`, the URL has no filter after Clear. Check: desktop; a member; open /search; set a filter; press Clear. Expected: the URL has no filter at once.
```

Use the short form for the other QA results:

```markdown
### {{TICKET_PREFIX}}-<n> — <summary>

QA: Not returned. QA failure <date>. Last work: <commit, PR or comment> <date>.
```

```markdown
### {{TICKET_PREFIX}}-<n> — <summary>

QA: Returned too soon. Verify <date> on <server>, web <build> (built <time>). Fix <sha> on {{BASE_BRANCH}} at <time>.
Proposed comment: "<two or three sentences for QA: the fix commit and its time, the build that QA used, and a request to verify again on a newer build>"
```

Put the scenarios with one cause in one row. Write the symptom in one line. If a ticket belongs to a
different feature than the other tickets of the group, add one line at the end that says so.
