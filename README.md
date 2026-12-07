# Claude dev workflow

Six [Claude Code](https://claude.com/claude-code) skills that take tracker tickets to draft PRs and
look after the PRs afterwards. Each one checks its work against the spec, reviews it with a fresh
agent and checks it in the browser. A small shared kit of rules and tools keeps several terminals
from stepping on each other.

| Skill | What it does |
| --- | --- |
| `/work` | Fixes tickets from your todo stage (or the keys you paste), batches related tickets, verifies, reviews, checks in the browser, and opens one draft PR per unit. `--returned` fixes the tickets that QA sent back. |
| `/feature` | Builds one feature from its ticket, spec and Figma design. Stops once at the plan when the feature is big. |
| `/prs` | Looks after your open PRs: answers review comments, fixes valid ones, merges the base branch on conflicts or failed builds, replies and resolves threads. `--watch` checks every 30 minutes. `--test` tests each PR in the local app and records a video. |
| `/gaps` | Read-only. Lists what the backend or the design still has to add for a ticket or a PR, with evidence from the backend clone and quotes from the spec. |
| `/triage` | Read-only report of your todo stage: batches, big tickets, tickets waiting for QA. `developing` moves in-progress tickets without a PR back to the todo stage. |
| `/e2e` | Writes Playwright e2e tests for QA tickets whose test cases have IDs, runs them on the test server, opens a draft PR, and files a follow-up ticket for the cases that cannot have a test yet. |

## How it fits together

```
~/.claude/skills/<skill>/        the skills: SKILL.md plus the procedure files of each mode
~/.claude-dev-workflow/
  config.env                     your values (written by install.sh)
  docs/                          shared rules that every skill reads
    rules.md                     sources, code, git, terminals, reports, skill updates
    project.md                   the facts of your repository (your copy of project.example.md)
    verify.md review.md cases.md browser.md ship.md accounts.md
  bin/                           tools the skills call
    wf                           claims, slots, port pairs, `wf sync`, `wf need`
    match-prs                    finds open PRs and unfinished branches for ticket keys
    watch-prs                    waits for new PR activity without using tokens
    cases                        reads test cases from the specs repository
  runs/                          one report file per run
  state/                         claims and locks
```

- `wf take` claims tickets and branches for one terminal, so two sessions never work on the same
  ticket. A claim of a session that ended is freed only when it left no unsaved or unpushed work.
- `wf slot heavy -- <command>` limits installs, type checks and tests to four at once on the
  machine. `wf slot e2e` allows one e2e run.
- `wf ports` gives each run its own port pair for the local apps.
- Each run writes a report file. At the end, the skill counts the problems that came back in
  several runs and proposes changes to the skill files. Nothing changes until you choose.

## Requirements

- Claude Code, `git`, the GitHub CLI `gh` (logged in), `python3`, `jq` and `perl`.
- A [YouTrack](https://www.jetbrains.com/youtrack/) MCP server for the tracker calls
  (`search_issues`, `get_issue`, `update_issue`, `add_issue_comment`, `create_issue`,
  `link_issues`). The queries use the YouTrack search syntax. Another tracker needs changes in the
  tracker calls of the skill files.
- The Playwright MCP server for the browser checks, started with `--caps=devtools` for video and
  with `--secrets` for logins from `accounts.env`.
- Optional: the Figma MCP server for `/feature` and `/gaps`.
- Optional: a local clone of a specs repository and of the backend repository. `/gaps` needs both.

## Install

```bash
git clone git@github.com:<owner>/claude-dev-workflow.git
cd claude-dev-workflow
cp config.example.env config.env
cp project.example.md project.md
# fill in config.env and project.md
./install.sh
```

`install.sh` fills your values into the skill files and copies them to `~/.claude/skills/`. It copies
the kit to `~/.claude-dev-workflow/`. It stops when a skill with the same name already exists. Use
`./install.sh --force` to move the existing skill folders to `~/.claude-dev-workflow/backup/` and
install over them. It keeps `runs/`, `state/` and `accounts.env`.

To change a skill, edit it in your clone and run `./install.sh --force` again. Accepted skill updates
from a run are made in the installed copy. Copy them back to your clone, so that the next install
keeps them.

## Configuration: `config.env`

Use double quotes around each value, and no `$` or backticks. A `~` at the start of a path is
expanded.

| Key | Meaning |
| --- | --- |
| `GITHUB_LOGIN` | Your GitHub login. `match-prs` treats PRs of this login as yours. |
| `BRANCH_PREFIX` | Branches are named `<prefix>/<TICKET_PREFIX>-<n>`. |
| `APP_GITHUB` | `owner/name` of the app repository. |
| `APP_REPO_DIR` | Path of the main checkout of the app repository. |
| `BASE_BRANCH` | The branch that PRs target, for example `develop` or `main`. |
| `SOURCE_DIRS` | The folders with app code, for `git grep` (space separated). |
| `SPECS_DIR`, `SPECS_GITHUB`, `SPECS_CASES_DIR` | The specs clone, its `owner/name`, and the folder of the test case files in it. Empty when there is no specs repository. |
| `BACKEND_DIR`, `BACKEND_GITHUB` | The backend clone and its `owner/name`. Empty when there is none. |
| `TICKET_PREFIX` | The project key of the tracker, for example `ABC` in `ABC-123`. |
| `TRACKER_URL` | Base URL of YouTrack. Issue links are `<url>/issue/<key>`. |
| `TRACKER_LOGIN` | Your tracker login, for the `for:` queries and as the assignee of follow-up tickets. |
| `FEATURE_FIELD` | The custom field that groups tickets by feature. |
| `STAGE_FIELD`, `STAGE_TODO`, `STAGE_IN_PROGRESS`, `STAGE_TESTING`, `STAGE_BLOCKED` | The workflow field and its values. |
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
| `MEMORY_DIR` | The Claude Code memory folder of the app repository, where your decisions per ticket live. |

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
| E2e | Test folder conventions, the run and type check commands, the server check, the reviewer. |
| Backend map | Where the backend clone keeps endpoints, types, errors, permissions and events. |
| Published API schema | The URL of the published API schema, and how to build against an unmerged backend PR. |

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

Put logins in `~/.claude-dev-workflow/accounts.env` as `<FOLDER>_<ROLE>_LOGIN` and
`<FOLDER>_<ROLE>_PASSWORD`, where the folder is the worktree folder in capitals. The skills only
read the names. Playwright puts in the values when it is started with `--secrets`. See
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
rm -rf ~/.claude/skills/{work,feature,prs,gaps,triage,e2e} ~/.claude-dev-workflow
```
