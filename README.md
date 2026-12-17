# Claude dev workflow

Six agent skills for [Claude Code](https://claude.com/claude-code),
[Codex](https://developers.openai.com/codex) and [Antigravity](https://antigravity.google) that take
tracker tickets to draft PRs and
look after the PRs afterwards. Each one checks its work against the spec, reviews it with a fresh
agent and checks it in the browser. A small shared kit of rules and tools keeps several terminals
from stepping on each other.

| Skill | What it does |
| --- | --- |
| `/work` | Fixes tickets from your todo stage (or the keys you paste), batches related tickets, verifies, reviews, checks in the browser, and opens one draft PR per unit. `--returned` fixes the tickets that QA sent back. `--blocked` makes the small backend change that a blocked ticket waits for, in a backend draft PR, and then the app ticket on top of it. |
| `/feature` | Builds one feature from its ticket, spec and Figma design. Stops once at the plan when the feature is big. |
| `/prs` | Looks after your open PRs, also in the backend and specs repositories if you want: answers review comments, fixes valid ones, merges the base branch on conflicts or failed builds, replies and resolves threads. `--watch` checks every 30 minutes. `--test` tests each PR in the local app and records a video. |
| `/gaps` | Read-only. Lists what the backend or the design still has to add for a ticket or a PR, with evidence from the backend clone and quotes from the spec. |
| `/triage` | A report of your todo stage: batches, big tickets, tickets waiting for QA. It moves tickets with an open blocker to the blocked stage. `developing` and `blocked` clean up those two stages. |
| `/e2e` | Writes Playwright e2e tests for QA tickets whose test cases have IDs, runs them on the test server, opens a draft PR, and files a follow-up ticket for the cases that cannot have a test yet. |

The skills use the open `SKILL.md` format, so the same files work in the three tools. Start a skill
with `/work` in Claude Code and Antigravity, and with `$work` in Codex. The places where the tools
differ (subagents, worktrees, reviews, background jobs) are described once in
[`kit/docs/agents.md`](kit/docs/agents.md).

## A day with several terminals

Each skill can run in its own terminal at the same time. The rule is **one terminal, one folder**
(a separate clone or worktree for each). Before a terminal changes anything, it claims its tickets,
its branch and its ports, so two terminals never do the same work.

| Terminal | You type | When it needs you |
| --- | --- | --- |
| 1 Tasks | `/work --returned`, then `/work` | To approve the plan of `--returned` |
| 2 PRs | `/prs --watch` | Only for the decisions that it lists |
| 3 Triage | `/triage developing`, then `/gaps` or `/e2e` | To read the report |
| 4 Feature A | `/feature ABC-1 <figma link>` | To approve the plan of a big feature |
| 5 Feature B | `/feature ABC-2 <figma link>` | To approve the plan of a big feature |

When a terminal waits for you, it runs `wf need "<question>"`. That adds a line to
`~/.claude-dev-workflow/needs-you.md` and shows a desktop notification on macOS.

## How the commands work

The examples use `ABC` as the ticket prefix. Your prefix comes from `config.env`.

### `/work`

Fixes tickets and opens one draft PR for each unit. A unit is one ticket, or 2 to 5 tickets with
the same screen, component or root cause. Big tickets are skipped and listed as ready `/feature`
lines.

| Call | Meaning |
| --- | --- |
| `/work` | Your todo stage, without big tickets |
| `/work ABC-1 ABC-2` | Only these tickets. No size limit and no draft limit, because you chose them |
| `--all` | Also big tickets |
| `--simple` | Only small tickets, a quick review, and a scope guard of about 5 non-test files |
| `--returned` | The tickets that QA returned. Stops once at the plan, then runs one fixer per group in parallel and records video |
| `--blocked` | The blocked tickets that wait only for a small backend change. Stops once at the plan, then makes a backend draft PR and the app draft PR on its API schema. At most 2 backend drafts wait |
| `--limit N` | Stops when N of your draft PRs wait for review. Default 8 |
| `--count N` | At most N units in this run |
| `--exclude ABC-…` | Never these tickets. A C-number excludes only that test case |
| `--parallel N` | N fixers at once, each in its own worktree. Default 1 |
| `--check auto\|off\|full` | Browser check. `auto` checks only when the change is visible |
| `--video` | Records the browser check |
| `--server <name>` | The server for the browser check. Default `DEFAULT_SERVER` |

Before the first unit, `/work` builds a queue. It drops the tickets that are already in an open PR,
taken by another terminal, waiting for QA, blocked by another ticket, or meant for another skill
(e2e tickets go to `/e2e`, and the "Hand-off rules" of `project.md` name the others). Then it prints
the queue and starts without a question.

`--blocked` takes the blocked tickets whose only open blocker is a backend ticket. A reading agent
checks that the backend change is small, with the "Small change" rule of `project.md`, and writes a
plan for both parts. After your answer, for each ticket it:

1. Assigns the blocker to you, and makes the backend change in a new worktree of the backend clone.
2. Runs the backend checks of `project.md`, gets a fresh review, and opens a backend draft PR.
3. Waits for the CI check of that PR, so that the API schema of the PR exists.
4. Builds the API client on that schema, and fixes the app ticket as a normal unit, with a draft PR
   that names the backend PR.

It needs `backend` in `OTHER_PR_REPOS` and a "Backend changes" section in `project.md`.

### `/feature`

Builds one feature from its ticket, the spec and the Figma design. A feature is big when it adds a
page or a route, touches more than one app, needs more than about 8 non-test files, or has an
unclear spec. A big feature stops once and shows the plan. After your answer, it does not stop again
before the draft PR.

| Call | Meaning |
| --- | --- |
| `/feature ABC-1 <figma link>` | Build this feature |
| `--plan` | Always stop at the plan |
| `--video` | Records the browser check |
| `--server <name>` | The server for the browser check |

If the spec and Figma disagree, it follows the spec and reports the difference. If two specs
disagree, it asks.

### `/prs`

Looks after your open PRs. On a ready PR it handles review comments, merge conflicts and failed
builds. On a draft it handles only conflicts and failed builds, unless you name the draft.

| Call | Meaning |
| --- | --- |
| `/prs` | All your open PRs, one pass |
| `/prs here` | The PR of the current branch. It shows your uncommitted changes and asks before it commits them |
| `/prs 5305 5373 api#4066` | Only these PRs. A PR of the backend or specs repository has the repository name in front |
| `--watch` | Checks every 30 minutes until you stop it |
| `--test` | Tests each PR in the local app and records a video. Fixes nothing |
| `--fix-tests` | Fixes the real problems that the last `--test` run found |
| `--parallel N` | N PRs at once. Default 3 |
| `--exclude 5305,api#4066` | Never these PRs |
| `--server <name>` | The server for `--test` |

For each PR:

1. A collector reads the unresolved threads, the new comments, the merge state and the build state.
   It skips a PR with local work that is not pushed.
2. A fixer agent works in its own worktree. It gives each comment a verdict: Valid, Partly valid,
   Already fixed, Not valid, Question, Decision, Too big or No action. It fixes the valid ones with
   a test, and merges the base branch when the PR has a conflict or a failed build.
3. A fresh reviewer agent checks the verdicts, the fixes, the conflict resolutions and the draft
   replies. It never sees the reasons of the fixer.
4. The fixer applies the findings, pushes, replies to each thread and resolves the fixed threads.
5. The collector runs again, and the report lists what still needs you: decisions, items that are
   too big, and build failures that stay.

`--watch` stays cheap:

- A small script checks GitHub every 30 minutes without the agent, so a quiet check uses no tokens.
- The agent wakes up only for a new comment, a new conflict or a new failed build.
- Comments from people always start a run. After 2 rounds of bot comments on a PR, new bot comments
  are only listed.
- Items that wait for your decision are remembered, so they do not start a run again.
- It never merges the base branch only because the base branch moved.

With `OTHER_PR_REPOS="backend specs"` in `config.env`, `/prs`, `--watch` and `/triage` also cover
your open PRs in the backend and specs repositories. The main session makes a worktree of the clone
for each such PR, under `~/.claude-dev-workflow/worktrees/`. The fixer uses the "Backend changes"
or "Specs changes" section of `project.md` for the checks, the commit format and the scope guard,
and the instruction files of that repository for the code rules. `--test` stays with the app
repository.

### `/gaps`

Read-only. It lists what the backend or the design must add.

| Call | Meaning |
| --- | --- |
| `/gaps` | The current branch, with uncommitted and untracked files |
| `/gaps ABC-1` | A full report for a ticket: each requirement is Available, Partial, In open PR, Merged but not published, or Missing |
| `/gaps --short` | A short text to paste to the backend team or a backend bot: what is missing and the spec link, nothing about how |
| `/gaps --pr 4502` | What this PR could not finish, as a handoff for the backend team and the designer, with the spec sentence for each item |

It checks every item against the backend clone, so it never asks for something that already exists.

### `/triage`

Sorts tickets and writes no code.

| Call | Meaning |
| --- | --- |
| `/triage` | A report of your todo stage: batches, quick tickets, big tickets, tickets that QA returned, tickets waiting for QA, each with the command that starts it. The only change: a todo ticket with an open blocker (an unresolved "depends on") moves to the blocked stage |
| `/triage developing` | Moves an in-progress ticket with an open blocker to the blocked stage. Moves the in-progress tickets that have no open PR (in the app repository or in `OTHER_PR_REPOS`) and no claim to the testing stage when a fix is merged and QA did not return it, else back to the todo stage |
| `/triage blocked` | Moves the blocked tickets whose blockers are all done, or that have no "depends on" link, to the in-progress stage when they have an open PR, else to the todo stage |

### `/e2e`

Writes Playwright e2e tests for QA tickets whose test cases have IDs.

| Call | Meaning |
| --- | --- |
| `/e2e` | A report: which e2e tickets can have tests now, which cannot, and why. Then it stops |
| `/e2e ABC-1 ABC-2` | Writes the tests, runs them on the test server, opens a draft PR, creates a follow-up ticket for the test cases that cannot have a test yet, and updates the source ticket |

Before any run, it checks the test server with the "Server check" of `project.md`. A broken server
makes every test fail, and a failure then looks like a bug in the spec.

## The path of every ticket

`/work` and `/feature` follow the same steps for each unit:

1. Check that the folder is clean. Claim the tickets and the branch.
2. Read the ticket, the comments, the spec, the design and the code. **Pick the test cases.**
3. Fix or build. Run the verify commands of `project.md`.
4. Check for conflicts with the open PRs. If the ticket is already in your PR, continue there. If the
   fix conflicts with your PR, put it on top of that PR.
5. Review: `/code-review low` for `--simple`, a fresh agent for normal work, and `/code-review high`
   plus a fresh agent for a big feature. Apply the findings.
6. **Check the test cases**, in the browser when the change is visible. `--video` records them.
7. Open a draft PR with the results. Release the claim.

If a unit cannot be finished, its work is committed to a local `wip/` branch and the run continues.
Nothing is reset or deleted.

### Test cases

| Step | Rule |
| --- | --- |
| Find | The C-numbers in the ticket, then the spec link, then a search by feature name. If nothing fits, the ticket text is the list, and the report says so |
| Filter | Cases only for iOS or Android are hidden |
| Pick | Up to 5 basic flow cases for each page, then up to 5 touched cases for each ticket. A case that failed in QA is always picked. The reviewer checks the list |
| Result | Pass (real data), Fail, Not proven (only with fake data or a mock), or Not checked (with the reason) |

When a case fails, the agent runs the same case on the base branch:

| Why it fails | What happens |
| --- | --- |
| It also fails on the base branch, and the ticket does not ask for it | Reported. The PR opens |
| This change broke it, or the ticket asks for it | The agent fixes it |
| It needs the backend | The PR opens as "Part of", with a backend gap row |
| It cannot be fixed for another reason | No PR. The work stays on a `wip/` branch |

## How the skills propose changes to themselves

The skills learn from their runs, but they never change themselves without you. Every run of
`/work`, `/feature`, `/prs`, `/e2e`, `/triage` and `/gaps` does these four steps. The rules are in
"Skill updates" of `kit/docs/rules.md`.

1. **Watch.** During the run, the main session writes down each problem that a rule in a skill file
   could prevent next time. It writes one line for each problem in the `## Patterns` section at the
   end of the run file `~/.claude-dev-workflow/runs/<run>.md`. These problems count:
   - a review finding that the author had to fix (from an agent, `/code-review`, a bot or a person);
   - a PR review comment that states a general rule;
   - a correction that you made in the session;
   - a check that failed for a cause that no skill file names;
   - a step of a skill file that was wrong, missing or not clear.

   A line names the type of problem in general words, plus the evidence:

   ```markdown
   ## Patterns

   - a new explanatory comment in the code — https://github.com/my-org/my-app/pull/12#discussion_r1
   - a test that passes without the fix — packages/search/Filters/index.test.tsx:40
   ```

2. **Count.** At the end of the run, it reads the `## Patterns` sections of all runs, oldest first.
   Two lines are the same pattern when one rule prevents both. A pattern becomes a proposal when it
   showed two or more times, in this run or in earlier runs, or when a human reviewer or you stated
   it as a general rule. If a skill file already has the rule and the run still broke it, the
   proposal is a check that catches it, for example a question for the reviewer.

3. **Propose.** The report ends with a **Skill updates** list. Each proposal has a number, the
   pattern, how many times it showed, the evidence, the file to change, and the exact lines to add
   or change:

   ```markdown
   **Skill updates**

   1. A new explanatory comment in the code: 3 times (#12, #15, #19).
      File: ~/.claude-dev-workflow/docs/review.md
      + 7. Does the diff add a comment that the code rules forbid? Report it as `rule`.

   Apply which skill updates?
   ```

4. **Decide.** Nothing changes until you answer. The skill then edits only the proposals that you
   chose, in the files of your clone of this repository (the installer records where your clone
   is). It keeps the placeholders in double braces. Then it runs `install.sh`, which updates the
   installed copies for every tool. It does not commit: you review the diff in your clone and
   commit it. Then it writes one line for each answer under `## Patterns`:

   ```markdown
   - Decided: a new explanatory comment in the code — applied in kit/docs/review.md
   - Decided: a test that passes without the fix — rejected
   ```

   A rejected pattern is never proposed again. After an applied change, only the new lines count, so
   a rule that does not work shows up again as a new proposal.

## How it fits together

```
~/.claude/skills/<skill>/        the skills for Claude Code
~/.agents/skills/<skill>/        the skills for Codex
~/.gemini/config/skills/<skill>/ the skills for Antigravity
~/.claude-dev-workflow/
  config.env                     your values (written by install.sh)
  skills/<skill>/                the shared copy that the skill files point to
  docs/                          shared rules that every skill reads
    rules.md                     sources, code, git, terminals, reports, skill updates
    agents.md                    how each step works in Claude Code, Codex and Antigravity
    project.md                   the facts of your repository (your copy of project.example.md)
    verify.md review.md cases.md browser.md ship.md accounts.md
  bin/                           tools the skills call
    wf                           claims, slots, port pairs, `wf sync`, `wf need`, `wf login`
    match-prs                    finds open PRs and unfinished branches for ticket keys
    watch-prs                    waits for new PR activity without using tokens
    cases                        reads test cases from the specs repository
  runs/                          one report file per run
  state/                         claims and locks
  worktrees/                     worktrees of the backend and specs clones for /prs and /work --blocked
```

- `wf take` claims tickets and branches for one terminal, so two sessions never work on the same
  ticket. A claim of a session that ended is freed only when it left no unsaved or unpushed work.
- `wf slot heavy -- <command>` limits installs, type checks and tests to four at once on the
  machine. `wf slot e2e` allows one e2e run.
- `wf ports` gives each run its own port pair for the local apps.
- Each run writes a report file. At the end, the skill counts the problems that came back in
  several runs and proposes changes to the skill files. Nothing changes until you choose.

## Requirements

- One or more of Claude Code, Codex and Antigravity. The skills work best with subagents: Claude
  Code and Antigravity have them, and current Codex releases turn them on by default. Without
  subagents, the skills do the work one step after the other ("No subagents" in
  [`kit/docs/agents.md`](kit/docs/agents.md)).
- The tool must be allowed to use the network and to write outside the session folder. In Codex,
  this needs a change of the sandbox settings ("Sandbox and permissions" in `kit/docs/agents.md`).
- `git`, the GitHub CLI `gh` (logged in), `python3`, `jq` and `perl`.
- A [YouTrack](https://www.jetbrains.com/youtrack/) MCP server for the tracker calls
  (`search_issues`, `get_issue`, `update_issue`, `add_issue_comment`, `create_issue`,
  `link_issues`). The queries use the YouTrack search syntax. Another tracker needs changes in the
  tracker calls of the skill files.
- The Playwright MCP server for the browser checks, started with `--caps=devtools` for video. Add
  `--secrets <ACCOUNTS_FILE>` only when the app has no login API (`LOGIN_URL` empty).
- Optional: the Figma MCP server for `/feature` and `/gaps`.
- Optional: a local clone of a specs repository and of the backend repository. `/gaps` needs both.

## Install

For the Welley `web-apps` repository, follow [`web-apps/SETUP.md`](web-apps/SETUP.md). It lists what
to connect, a filled-in `config.env`, and a ready `project.md` in
[`web-apps/project.md`](web-apps/project.md).

For another repository:

```bash
git clone git@github.com:<owner>/claude-dev-workflow.git
cd claude-dev-workflow
cp config.example.env config.env
cp project.example.md project.md
# fill in config.env and project.md
./install.sh
```

`install.sh` fills your values into the skill files and copies them to the skill folder of each tool
in `AGENT_TOOLS`:

| Tool | Skill folder | Start a skill |
| --- | --- | --- |
| `claude` | `~/.claude/skills/` | `/work` |
| `codex` | `~/.agents/skills/` | `$work` |
| `antigravity` | `~/.gemini/config/skills/` | `/work` |

It also copies the kit and a shared copy of the skills to `~/.claude-dev-workflow/`. It keeps
`runs/`, `state/` and `accounts.env`.

Run `./install.sh` again after each change: it replaces the skills that it installed before. It stops
when a skill with the same name came from somewhere else. Then `./install.sh --force` moves that
folder to `~/.claude-dev-workflow/backup/` and installs over it.

To change a skill, edit it in your clone and run `./install.sh` again. Accepted skill updates from a
run are made in your clone too, so commit them there to keep them. Install from the clone that you
want the updates to go to: the installer records its path.

## Configuration: `config.env`

Use double quotes around each value, and no `$` or backticks. A `~` at the start of a path is
expanded.

| Key | Meaning |
| --- | --- |
| `AGENT_TOOLS` | The tools to install for, space separated: `claude`, `codex`, `antigravity`. |
| `GITHUB_LOGIN` | Your GitHub login. `match-prs` treats PRs of this login as yours. |
| `BRANCH_PREFIX` | Branches are named `<prefix>/<TICKET_PREFIX>-<n>`. |
| `APP_GITHUB` | `owner/name` of the app repository. |
| `APP_REPO_DIR` | Path of the main checkout of the app repository. |
| `BASE_BRANCH` | The branch that PRs target, for example `develop` or `main`. |
| `SOURCE_DIRS` | The folders with app code, for `git grep` (space separated). |
| `SPECS_DIR`, `SPECS_GITHUB`, `SPECS_CASES_DIR` | The specs clone, its `owner/name`, and the folder of the test case files in it. Empty when there is no specs repository. |
| `BACKEND_DIR`, `BACKEND_GITHUB` | The backend clone and its `owner/name`. Empty when there is none. |
| `OTHER_PR_REPOS` | `backend`, `specs`, both or empty. `/prs`, `--watch` and `/triage` also cover your PRs in these repositories, and `/work --blocked` needs `backend`. Empty: only the app repository. |
| `TICKET_PREFIX` | The project key of the tracker, for example `ABC` in `ABC-123`. |
| `TRACKER_URL` | Base URL of YouTrack. Issue links are `<url>/issue/<key>`. |
| `TRACKER_LOGIN` | Your tracker login, for the `for:` queries and as the assignee of follow-up tickets. |
| `FEATURE_FIELD` | The custom field that groups tickets by feature. |
| `STAGE_FIELD`, `STAGE_TODO`, `STAGE_IN_PROGRESS`, `STAGE_TESTING`, `STAGE_BLOCKED`, `STAGE_RELEASED` | The workflow field and its values. A blocker in the testing or released stage counts as done. |
| `QA_BOT_NAME` | How the skills name the bot or team that verifies tickets, for example `the QA bot`. |
| `QA_BOT_LOGIN` | GitHub login of a review or QA bot. `/prs --watch` stops after two rounds of bot comments. Can be empty. |
| `QA_BOT_STATUS_HEADING` | The first line of a bot status comment that `/prs` ignores. Can be empty. |
| `QA_FAIL_TEXT` | The text of a QA comment that reports a failed verification. |
| `IGNORED_CHECKS` | CI checks that a merge of the base branch cannot fix, comma separated. Can be empty. |
| `E2E_TAG` | The tag of e2e tickets, also used as the prefix of the test case lines in them. |
| `E2E_TESTS_DIR` | The folder of the e2e tests in the app repository. |
| `DEFAULT_SERVER` | The server the local apps use when `--server` is not given. |
| `USER_PORTS` | The ports your own dev server uses. The skills never touch them. |
| `RECORDINGS_DIR` | Where the browser check videos and the `/prs --test` results go. |
| `MEMORY_DIR` | The Claude Code memory folder of the app repository, where your decisions per ticket live. Can be empty, for example in Codex and Antigravity. |
| `ACCOUNTS_FILE` | The file with the test accounts, as `<ACCOUNT>_USER=…` and `<ACCOUNT>_PASS=…` lines. It can be the env file of your e2e tests. |
| `DEFAULT_ACCOUNT` | The account of a browser check that needs no special account, for example `USER1`. |
| `LOGIN_URL` | The login endpoint of the test server. `wf login` sends a JSON `POST` to it. Empty: the agent logs in through the login form, with Playwright `--secrets`. |
| `LOGIN_FIELDS` | The JSON names of the user and the password in the login request, for example `email password`. |
| `LOGIN_TOKEN_FIELD` | Where the login answer has the token, as a dotted path, for example `token` or `data.sessionKey`. Comma separated alternatives are tried in order. |
| `LOGIN_CHECK_URL` | An endpoint that answers 200 to `Authorization: Bearer <token>` while the token is valid. |
| `LOGIN_COOKIE` | The cookie that the app reads the token from. |

## Repository facts: `project.md`

`project.example.md` shows each section with example values. The skills read these sections by
name:

| Section | Used for |
| --- | --- |
| Setup | Commands that make a fresh worktree ready. |
| Verify commands, Verify notes | The format, lint, type check and test commands for a change. |
| CI checks | The checks that `/prs` runs locally after a merge of the base branch. |
| Never stage | Files that a commit must never include. |
| Code rules | Rules the reviewer agents check in every diff. |
| Docs to read | Guides for test quality or for special areas. |
| Risky areas | Areas that are never "small" and that a fixer must not change alone. |
| Hand-off rules | Ticket kinds that belong to another skill of yours. |
| Local apps, Browser notes | App names, servers, the start command, and tips for the browser check. |
| Test accounts | The servers that have the test accounts, and which account a case uses. |
| E2e | Test folder conventions, the run and type check commands, the server check, the reviewer. |
| Backend map | Where the backend clone keeps endpoints, types, errors, permissions and events. |
| Published API schema | The URL of the published API schema, and how to build against an unmerged backend PR. |
| Backend changes | The checks, the commit format, the scope guard and the CI check of the backend, for `/prs` and `/work --blocked`. "None." keeps the skills out of the backend. |
| Specs changes | The commit format of the specs repository, for `/prs`. |

## Test cases in the specs repository

`cases` and `/e2e` read test cases from YAML files under `SPECS_CASES_DIR`. Each case is one list
row with a C-number. A spec page (`.md`) sits next to its YAML file.

```yaml
Conversation list:
  - C106720: the list shows the newest room first
    platforms: web, ios, android
  - C106724: an empty room stays hidden
    e2e: candidate
```

A case without `platforms` counts for web. `e2e: candidate` marks a case that can have an e2e test.
Without a specs repository, the skills use the ticket text as the test case list.

## Test accounts for the browser check

The agents log in by themselves and never ask you to log in. Put the accounts in the file of
`ACCOUNTS_FILE` as `<ACCOUNT>_USER=…` and `<ACCOUNT>_PASS=…` lines. It can be the env file of your
e2e tests. The "Test accounts" section of `project.md` says which account a case uses.

- With `LOGIN_URL`: `wf login http://localhost:<port> --account USER2` logs in one time through the
  API and keeps the token in `~/.claude-dev-workflow/state/`, a file that only you can read. The
  next call checks the token with `LOGIN_CHECK_URL` and logs in again only when the token is no
  longer valid. All terminals share one token for each account, so a server limit on the sessions
  of an account is no problem. `wf login` writes a small Playwright snippet that sets
  `LOGIN_COOKIE` from the token file. The agent runs it with `browser_run_code_unsafe`, so no
  password or token is ever in the conversation.
- Without `LOGIN_URL`: the agent types the names `USER1_USER` and `USER1_PASS` into the login form.
  Playwright puts in the values when it is started with `--secrets <ACCOUNTS_FILE>`.

If the login fails, the cases that need it are Not checked, and the report says why. See
`kit/docs/accounts.md`.

## Tests of the tools

```bash
python3 kit/tests/test_tools.py
bash kit/tests/test_wf.sh
```

The tests use a temporary config and a temporary specs repository. They do not touch your installed
kit.

## Uninstall

```bash
for dir in ~/.claude/skills ~/.agents/skills ~/.gemini/config/skills; do
  rm -rf "$dir"/{work,feature,prs,gaps,triage,e2e}
done
rm -rf ~/.claude-dev-workflow
```
