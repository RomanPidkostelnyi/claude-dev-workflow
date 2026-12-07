# Test: check open PRs and record videos

This mode only tests. Do not fix code, commit, push, comment or change a ticket. The user can stop
it at any time. The next run skips each PR that has a result at the same head commit.

Only one tester run on the machine: start with `wf take <run> --branch pr-test`. Exit code 3 means
that another terminal tests now.

## 1. Prepare

1. Load `mcp__playwright__browser_start_video` with `ToolSearch`. If the tool is not found, stop and
   tell the user to start Claude Code again. `claude mcp get playwright` must show `--caps=devtools`
   in the arguments.
2. List the PRs, oldest first:

   ```bash
   gh pr list --author @me --state open --limit 100 \
     --json number,title,headRefName,headRefOid,isDraft,url | jq 'sort_by(.number)'
   ```

   If the user named PRs, keep only those.
3. Run `wf sync` and `wf slot fetch -- git fetch origin` once. The tester agents do not fetch.
4. The check worktree is `~/.claude-dev-workflow/state/pr-check-<folder of this terminal>`. If it
   does not exist: `git worktree add --detach <path> origin/{{BASE_BRANCH}}`. If it exists from a
   stopped run, use it again. Its path is fixed, so a new session finds it.
5. Look for a runner that a stopped run left: for each listener on 3170 to 3241
   (`lsof -nP -iTCP:3170-3241 -sTCP:LISTEN`), read its cwd with `lsof -a -p <pid> -d cwd`. Kill it
   only if the cwd is in this check worktree.
6. Write down if `.playwright-mcp/` exists in the cwd of this session, for the cleanup.
7. If `{{RECORDINGS_DIR}}/summary.md` does not exist, create it with this header:

   ```markdown
   | PR | Branch | Head | Tested | Server | Result | Tickets |
   | --- | --- | --- | --- | --- | --- | --- |
   ```

## 2. Test each PR

The recordings folder of a PR is `{{RECORDINGS_DIR}}/<branch without {{BRANCH_PREFIX}}/>/`. Do these
steps for one PR at a time. Start the next tester only after the last one reported, because all
testers share one browser, one worktree and one pair of ports.

1. If `result.md` in the recordings folder has the `headRefOid` of the PR, skip the PR.
2. Start a tester with the `Agent` tool: `subagent_type: general-purpose`, no isolation,
   `description: Test PR #<n>`, and this prompt:

   > Read `~/.claude/skills/prs/test.md`, the section "PR tester agent", and follow it.
   > PR: #<n> `<title>`. Branch: `<branch>`. Head: `<headRefOid>`.
   > Worktree: `<check worktree>`. Server: `<server>`. Run: `<run>`. Specs: `<specs commit>`.
   > Recordings: `<recordings folder>`. Runner log: `<scratchpad>/pr-<n>-local-apps.log`.

3. If the tester reports `Needs login`, its runner stays up. Ask the user to log in on
   `http://localhost:<host port>` in the Playwright browser window. This is the only question of the
   run. When the user answers, send the tester a message to continue. The browser keeps the login
   for the next PRs.
4. When the tester reports, write `result.md` in the recordings folder: the PR number and URL, the
   head commit as a line `- Head: <sha>`, the date and time, the server, the apps, the result as a
   line `- Result: <result>`, and the report of the tester without changes. Then add or replace
   the row of the PR in `summary.md`.
5. Print one line: `#<n> <result> → <recordings folder>`.

The result of a PR is one of these:

| Result         | Condition                                                   |
| -------------- | ----------------------------------------------------------- |
| Pass x/y       | All checks that were done are Pass with real data. x of y.  |
| Not proven x/y | No check failed, but one or more worked only with fake data. |
| Fail x/y       | One or more checks failed. x of y checks passed.            |
| Not testable   | The PR changes nothing that a page shows.                   |
| Not run        | The install or the runner failed. Give the error.           |

If an agent stops with a usage limit (HTTP 429), do not start a new agent. After the reset, send the
same agent a message to continue.

## 3. End

1. Kill each listener on the ports above whose cwd is the check worktree.
2. Remove the check worktree: `git worktree remove --force <check worktree>`.
3. Delete `.playwright-mcp/<run>/` in the cwd of this session. Also delete `.playwright-mcp/` if it
   did not exist before the run. Run `wf release <run>`.
4. Report the rows of this run from `summary.md`. Then give these lists, and remove a list that has
   no content:
   - **Fail:** the PR, the ticket, the IDs, and what the video shows.
   - **Not checked:** the PR, the check, and the reason.
   - **Not testable** and **Not run**, with the reasons.
   - **Skipped:** the PRs that already had a result at the same head commit.

## PR tester agent

You test one open PR of the user in the local app, and you record a video of each check. Do not fix
anything. Do not edit, commit or push a file, do not comment on the PR, and do not change a tracker
ticket. Do not run `git fetch`: the orchestrator fetched. Write all text for persons in the writing
style of the repository instruction files.

### Prepare the code

1. Run `cd <worktree>`, then `git checkout --detach <head>`. Make sure that `git rev-parse HEAD`
   gives the head.
2. Run the "Setup" commands of `~/.claude-dev-workflow/docs/project.md`, each inside
   `wf slot heavy -- …`. If they fail, return `Status: Install failed` with the error, and stop.

### Find what to check

1. Run `gh pr view <n> --json title,body,files`. The tickets of the PR are the keys in the title,
   the numbers before the colon of a batch title (`{{TICKET_PREFIX}}-2968, 2970: …`), and the
   `Fixes` and `Part of` lines of the body.
2. If the PR changes nothing that a running page shows (only tests, e2e specs, types, scripts, or
   build or lint config), return `Status: Not testable` with the reason, and stop.
3. For each ticket, call `get_issue` with `recentCommentsCount: 10`. Follow "Find" and "Pick" in
   `~/.claude-dev-workflow/docs/cases.md`. The test case list of the PR body comes first. If no
   test case fits, choose at most 5 checks for each ticket, from the first source that has them:
   - the rows that the PR body marks as Fixed, with the steps of its "How to test" block;
   - the failed scenarios of the latest verify comment of {{QA_BOT_NAME}} ("{{QA_FAIL_TEXT}}"), with
     the steps of its "How I checked" part;
   - the main requirements of the ticket description.
4. For each check, write the IDs (or a short name), the viewport (1440x900 for desktop, 390x844 for
   a mobile web ticket), the account, the page to open, the steps, and the expected result.
5. Choose the apps: each app that the PR changes, plus each app where a ticket shows (the tag in the
   summary, the description). Use the app names of the "Local apps" section of `project.md`.

### Check and record

Follow `~/.claude-dev-workflow/docs/browser.md` with your worktree, server, apps and runner log, and
record each check. You already ran the setup. Each of your checks is one row, with a result from
`cases.md`. A check with fake data is Not proven, never Pass.

Return this, with the line `PR: #<n>. Head: <sha>.` first, and no other text:

```markdown
Status: Checked | Needs login | Runner failed: <error>
Server: <server>. Apps: <apps>. Ports: <host port>/<apps port>. Runner PID: <pid, or stopped>.

| Ticket | Case | Result | What the video shows |
| --- | --- | --- | --- |

Recordings: <the absolute path of each file>
Console: <clean, or the errors>
Mocks: <none, or the endpoint and the reason>
Notes: <what looks wrong in the app, the PR text or the PR code, or none>
```

If you stopped before the check, return only these two lines:

```markdown
PR: #<n>. Head: <sha>.
Status: Install failed: <error> | Not testable: <reason>
```
