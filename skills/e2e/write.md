# Write the tests of one ticket

Goal: turn one e2e task from the tracker into green Playwright tests under `{{E2E_TESTS_DIR}}`, one
test per test case ID, following the rules below.

Every test case of the ticket ends in one of two places: a green test, or the missed list with its
reason. The missed list goes into the PR description, a follow-up ticket, and the source ticket.

Repositories:

- Frontend: the current worktree.
- Specs: the specs clone that `wf sync` prints (GitHub `{{SPECS_GITHUB}}`, main branch
  `{{BASE_BRANCH}}`). The YAML files there are the only source of test cases and IDs.

## Team rules (hard)

1. Implement only test cases that exist in the specs repository.
2. Every test has a real test case ID from the specs repository. Never create, guess, or reuse an
   ID. A test case without an ID is not implemented — list it in the report.
3. Follow the test writer guide that the "E2e" section of `project.md` names (Step 4).
4. Mobile is out of scope. Desktop only.
5. Do not change the default viewport or any other config.
6. Add the PR reviewer of the "E2e" section of `project.md` as a reviewer of the PR.
7. These rules cover the tests in `{{E2E_TESTS_DIR}}` only. Do not touch other test folders.

## Arguments

- A tracker URL (`{{TRACKER_URL}}/issue/{{TICKET_PREFIX}}-970/...`), a key (`{{TICKET_PREFIX}}-970`),
  or pasted ticket text or test cases with their IDs.

## Step 1 — Read the ticket

If you have a key or URL, call the tracker MCP `get_issue` (and `get_issue_comments` when the ticket
has comments). The e2e tickets have a fixed format:

- the spec YAML path in bold, plus a link to the spec page (`.md`) in the specs repository;
- one bullet per test case: `- **C101443**: <scenario text>`;
- one line per test case at the end: `{{E2E_TAG}}: C101443`.

Collect the list of `(ID, scenario text)` from the bullets and the `{{E2E_TAG}}:` lines. Pasted
text: take the same data from what the user pasted. A scenario without an ID goes to the missed list
(Step 6). Never take an ID from anywhere except the ticket and the specs repository.

## Step 2 — Check every ID in the specs repository

Read the specs repository without changing the local clone:

```bash
~/.claude-dev-workflow/bin/cases ids "C101443 C101444" --commit <specs commit>
```

Each line has the ID, `candidate`, `no-candidate` or `not on {{BASE_BRANCH}}`, the platform, the YAML
file and the text. For every ID:

| Result                                   | Action                                                       |
| ---------------------------------------- | ------------------------------------------------------------ |
| Found, the row has `e2e: candidate`      | Implement it. The YAML text wins if the ticket text differs. |
| Found, the row has no `e2e: candidate`   | Do not implement. Put it under "Rejected test cases".        |
| `not on {{BASE_BRANCH}}`                 | Do not implement. Report it (the specs PR is maybe open).    |

Then read the spec page that sits next to the YAML
(`git -C <specs clone> show "origin/{{BASE_BRANCH}}:<folder>/<name>.md"`) to understand the feature,
its states, and its texts. Do not add tests for other scenarios of that page, even when they look
easy.

## Step 3 — Prepare the branch

- Branch name: the `free_branch` of `match-prs --local`, based on `origin/{{BASE_BRANCH}}`.
- `run.md` already made and claimed the branch.
- If the e2e accounts file that `project.md` names is missing in this worktree, copy it from the
  main checkout (`{{APP_REPO_DIR}}`). Never print its content, not even masked.

## Step 4 — Write the tests

Read the test writer guide that the "E2e" section of `project.md` names, in full, and follow it as
the procedure for this step. Also read the instruction file of the e2e folder. Give the guide the
verified list from Step 2 as its input: `[ID] YAML scenario text`, one per line.

On top of that guide, obey the "E2e" section of `project.md` and these points:

- Test title: `"[C101443] <scenario text in lower-case test style>"`. A nightly run can read the ID
  from the title.
- Create the entities that the test needs in `beforeEach`, and delete them in `afterEach`.
- If the spec needs generated accounts, create them once in `beforeAll` and delete them in
  `afterAll`. Do not create new users for each test.
- Never call an endpoint that resets the server.
- Desktop only: no mobile flag and no viewport change.
- Do not edit the files that the "E2e" section of `project.md` lists under "Do not edit".
- A missing selector: use a selector that works on the deployed build, for example `getByRole`, and
  expose it through the page object. A new `data-testid` does not reach the deployed server until
  the merge and the deploy, so a test that uses it cannot pass there. If no selector works, add the
  test case to the missed list (Step 6). Add a `data-testid` to the app source (the only allowed
  change outside `{{E2E_TESTS_DIR}}`) only when the user explicitly asks for a local run.
- Follow the comment rules of the repository in the test code.
- No `waitForTimeout` and no fixed delays.

If a test case cannot have a correct test today, do not write a test that fails by design, and do
not use `test.skip` or `test.fixme`. Add the test case to the missed list (Step 6) and continue with
the other test cases. For example, the feature is not built, the backend does not support it, or the
spec and the live app do not agree. If no test case can have a test, give up the ticket as `run.md`
says.

## Step 5 — Run and check

1. Run the new spec file against the deployed test server with the run command of the "E2e" section
   of `project.md`. Always give the server URL and a line reporter. A run without the server URL can
   target localhost, and the default HTML reporter can stay alive after a failure and block the run.

   Do not start the apps locally. Run locally only when the user explicitly asks for it. Then use
   the "Start command" of `project.md` on a port pair from `wf ports`, and the local host URL.
2. When the run is green, run it again with `--repeat-each=3` to find flaky tests.
3. Type-check the e2e package with the type check command of `project.md`.
4. Format the touched files. If you changed app source, run the "Verify commands" of `project.md`
   for that package.
5. Restore the lockfile: `git checkout -- <lockfile>`.
6. Read the full diff. Remove unrelated changes, config changes, and fragile selectors.

Fix the failures that your change causes. If a test fails because of a product bug, do not hide it
with a looser assertion. Remove the test, add the test case to the missed list (Step 6), and report
the bug with the failing step.

## Step 6 — Check what is missed

Do this step after the last green run. Use the full ID list from Step 1, not the verified list from
Step 2, so that a rejected row stays visible.

1. **Find the IDs that have no test.** Each `MISSING` line is a missed test case. The second command
   prints the skipped IDs. A skipped test is also a missed test case.

   ```bash
   for id in C101443 C101444; do
     grep -rlF "[$id]" {{E2E_TESTS_DIR}} || echo "MISSING $id"
   done
   grep -rh -A2 -E 'test\.(skip|fixme)\(' {{E2E_TESTS_DIR}} | grep -oE '\[C[0-9]+\]' | sort -u
   ```

   If an ID is in a file that you did not change, that test case already has a test. Report this and
   do not write a second test. If your tests have an ID that is not in the ticket, remove those
   tests.

2. **Compare each written test with its scenario.** Read the YAML text one clause at a time and find
   the assertion for each clause. A clause with no assertion makes the test partial. A test is also
   partial if it passes only in a limited condition, for example only on a private group. Keep the
   test and write down the part that it does not check.

3. **Get the facts for each missed test case.**

   - Write what the spec says and what the app does. Check the app in a real browser against the
     deployed test server. If you read only the source code, write "This result comes from the
     source code only."
   - Write the date, the specs commit, the server, and the backend commit if you read the backend
     clone. A deploy can change a result overnight.
   - Find what the test case waits for. Search the tracker for an open ticket, and read its text to
     confirm that it covers the gap. Note its {{STAGE_FIELD}} and Assignee.
   - If the gap is in the backend, read the backend clone at the commit of `wf sync`.
   - If no open ticket covers the gap, write "None" and say which decision or new ticket is
     necessary. Never invent a ticket.

4. **Sort the missed test cases.** The follow-up ticket takes only IDs that passed Step 2, so this
   skill can read that ticket later.

   | Reason                                                  | Where it goes                    |
   | ------------------------------------------------------- | -------------------------------- |
   | The spec and the live app do not agree                  | PR and follow-up ticket          |
   | The feature is not built in the app                     | PR and follow-up ticket          |
   | The backend does not support it                         | PR and follow-up ticket          |
   | A product bug blocks the test                           | PR and follow-up ticket          |
   | The test server cannot make the necessary state         | PR and follow-up ticket          |
   | The deployed build does not have the code or a selector | PR and follow-up ticket          |
   | No ID, no `e2e: candidate`, or not on `origin/{{BASE_BRANCH}}` | PR only. The user decides. |
   | Mobile only (team rule 4)                               | PR only.                         |

## Step 7 — Prepare the PR description and the follow-up ticket

Write three files in the scratchpad directory: `{{TICKET_PREFIX}}-<n>-pr-body.md`,
`{{TICKET_PREFIX}}-<n>-follow-up.md`, and `{{TICKET_PREFIX}}-<n>-source-update.md`. Follow the
writing rules of the repository instruction files. Do not send anything yet. If nothing is missed,
do not write the follow-up file, and say in the other two that all test cases have a test.

### The "Not done" block

The PR body and the follow-up ticket contain the same block, with the same words. Put test cases
with the same reason under one heading.

```markdown
## Not done

These test cases have no test, because <the reason in plain words>. The checks ran on <date>
against specs commit `<sha>`, backend commit `<sha>` and the web app on <server>.

| Test case | Why there is no test | Waits for | Open ticket |
| --- | --- | --- | --- |
| C101700 | The highlight of the target message does not go away. | A frontend fix | {{TICKET_PREFIX}}-386 ({{STAGE_TODO}}, dev.login) |
| C104014 | The slug field removes the space, so no error shows. | A decision of the spec owner | None |

### C101700

- **Spec:** <what the spec says>
- **Live app:** <what the app does, and how you checked it>
- **Needed:** <what must happen, and who must do it>

## Existing tests to extend

- **C100437** runs only on a private group, because <reason>. When <ticket> is complete, move this
  test to a public group.
```

Remove "Existing tests to extend" if no test is partial.

### The PR body

Follow the PR message rules of the repository instruction files, if they have any:

```markdown
<2-5 plain sentences: which scenarios now have e2e coverage, x of y test cases, and why the other
test cases have no test.>

The ticket is [{{TICKET_PREFIX}}-<n>]({{TRACKER_URL}}/issue/{{TICKET_PREFIX}}-<n>). The other <z> test
cases move to [<follow-up ticket>](<link>).

---

## Done

- **C101685:** <the scenario in one short sentence>

If the user asked for a local run and a test needs a new `data-testid`, say that it passes only on
a local build until this PR is deployed.

<the "Not done" block>

## Rejected test cases

<only rows from the "PR only" lines of the Step 6 table, each with its reason>

## Product problems

<bugs that the runs found and this PR does not fix, each with the failing step>

## Details

<the spec YAML path, the specs commit, the data lifecycle, the added selectors, and the commands you
ran with their results>
```

Remove each section that has no content. End the body with the attribution line.

### The follow-up ticket

Use the same format as the e2e tickets, because Step 1 reads this format when this skill runs on the
follow-up ticket. Summary: `E2E tests for <spec page name>, remaining cases: C101700, C104014`.
Description:

```markdown
Write the e2e tests for these QA scenarios of **<spec YAML path>** (spec page: <link to the .md file
on {{BASE_BRANCH}}>). Start the title of each test with its scenario id, for example `[C1234] ...`.

These test cases remain from [{{TICKET_PREFIX}}-<n>]({{TRACKER_URL}}/issue/{{TICKET_PREFIX}}-<n>).
[PR #<pr>](https://github.com/{{APP_GITHUB}}/pull/<pr>) covers the other <x> test cases.

<the "Not done" block>

## Scenarios

- **C101700**: <the YAML text>
- **C104014**: <the YAML text>

{{E2E_TAG}}: C101700
{{E2E_TAG}}: C104014
```

| Field              | Value                                                     |
| ------------------ | --------------------------------------------------------- |
| Type               | Task                                                      |
| Priority           | Normal                                                    |
| {{STAGE_FIELD}}    | {{STAGE_BLOCKED}}                                         |
| {{FEATURE_FIELD}}  | The value of the source ticket                            |
| Assignee           | `{{TRACKER_LOGIN}}`                                       |
| Verifier           | The verifier of the "E2e" section of `project.md`, if set |

Links: `relates to` the source ticket, and `depends on` each ticket in the "Open ticket" column.

### The source ticket update

The source ticket gets two changes. The follow-up ticket has the details for each test case, so
these texts stay short.

A new section in the description:

```markdown
## Status on <date>

- **Has a test, in draft PR [#<pr>](<link>):** C101685, C103992.
- **Moved to [{{TICKET_PREFIX}}-<m>](<link>):** C101700, C104014. These test cases have no test,
  because <the reason in plain words>.

| Test case | Why there is no test | Waits for |
| --- | --- | --- |
| C101700 | The highlight of the target message does not go away. | {{TICKET_PREFIX}}-386 |
| C104014 | The slug field removes the space, so no error shows. | No ticket yet. A decision of the spec owner is necessary. |
```

A comment:

```markdown
Draft PR [#<pr>](<link>) adds the e2e tests for <x> of the <y> test cases.

**Done (<x>):** C101685, C103992

**Not done (<z>):** <the same table as in the description>

We will write these tests in [{{TICKET_PREFIX}}-<m>](<link>).
```

## Step 8 — Final check

There is no stop. Make sure that the PR body, the follow-up ticket and the source ticket update
agree, and write them in the run file.

## Step 9 — Follow-up ticket, commit, push, draft PR, source ticket

Create the ticket first, because the PR body needs the link of the ticket. If nothing is missed,
start at item 5.

1. Search the tracker for each ID of the follow-up ticket: `project: {{TICKET_PREFIX}} C101700`. If
   an open ticket other than the source ticket has the ID, leave this ID out of the follow-up
   ticket, write the other ticket in the "Open ticket" column, and report it. If no ID remains,
   create no follow-up ticket.
2. Create the ticket with `create_issue`, with the fields from Step 7. Leave out the PR sentence
   until item 8.
3. Add the links with `link_issues`. The `targetIssueId` is the new ticket.
4. Try to set the `{{E2E_TAG}}` tag with `manage_issue_tags`. If the tracker refuses it, say in
   your report that the tag is not set.
5. Stage only your files with `git add <paths>`. Never `git add -A`. Do not stage the lockfile or
   the e2e accounts file.
6. Commit: `test(e2e): <feature> (C101443, C101444, C101445)` with the attribution trailer.
7. Put the ticket link in the PR body. Push and open a **draft** PR into `{{BASE_BRANCH}}` with the PR
   reviewer of `project.md` (leave out `--reviewer` if `project.md` names none):

   ```bash
   gh pr create --draft --base {{BASE_BRANCH}} --reviewer <PR reviewer of project.md> \
     --title "{{TICKET_PREFIX}}-<n>: e2e for <feature> (C101443, C101444, C101445)" --body-file <file>
   ```

8. Add the PR sentence to the follow-up ticket description with `update_issue`.
9. Read the source ticket again with `get_issue`. Put the "Status on <date>" section immediately
   above the first `{{E2E_TAG}}:` line. Send the full text with `update_issue`, because this call
   replaces the whole description. Keep all other text, and keep every `{{E2E_TAG}}:` line, also for
   the test cases that moved. If the description already has a "Status on" section, replace that
   section.
10. Add the comment with `add_issue_comment`. Do this last, because a comment cannot be edited.
11. Do not mark the PR ready for review. The {{STAGE_FIELD}} stays {{STAGE_IN_PROGRESS}}. Do not
    change the other fields or the tags of the source ticket.
12. Report the PR link and the ticket links.

If the harness refuses a tracker call, do not try another path. If it refuses `create_issue`, write
"a follow-up ticket" in the PR body and in the status section, and continue with the PR. Do not add
the comment until the follow-up ticket exists. Give the user the texts that you could not send.

If the missed list changes after this step, update the PR body, the follow-up ticket description,
and the status section so that they agree. Add a new comment on the source ticket that says what
changed.
