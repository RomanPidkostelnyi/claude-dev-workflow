# Set up the workflow for web-apps

This guide sets up the six skills for the Welley `web-apps` repository, the same way the author uses
them. It takes about 30 minutes. Read the main `README.md` first for what each command does.

The result:

- Three clones side by side: `web-apps`, `specs` and `platform`.
- One worktree of `web-apps` for each terminal.
- The YouTrack, Playwright and Figma MCP servers connected in your tool: Claude Code, Codex or
  Antigravity.
- The skills in the skill folder of your tool, and the kit in `~/.claude-dev-workflow/`.

## 1. Tools

| Tool | Check | Install |
| --- | --- | --- |
| Claude Code, Codex or Antigravity | `claude --version`, `codex --version`, or the Antigravity app | https://claude.com/claude-code, https://developers.openai.com/codex, https://antigravity.google |
| GitHub CLI, logged in with access to `Welley-Social` | `gh auth status` | `brew install gh`, then `gh auth login` |
| git, python3, perl | `git --version; python3 --version; perl -v` | Xcode command line tools |
| jq | `jq --version` | `brew install jq` |
| pnpm (the version of the repository) | `pnpm --version` | `corepack enable` in the `web-apps` folder |
| Java 21, only for platform PRs (`/prs` on a platform PR, `/work --blocked`) | `/usr/libexec/java_home -v 21` | `brew install --cask temurin@21` |

## 2. Repositories

Clone the three repositories side by side. The paths below are the ones of the author. Other paths
work, but then change them in `config.env` (step 5).

```bash
mkdir -p ~/Desktop/code_projects && cd ~/Desktop/code_projects
gh repo clone Welley-Social/web-apps
gh repo clone Welley-Social/specs
gh repo clone Welley-Social/platform
```

- `web-apps` is the main checkout. The skills copy `e2e/.env` from it. Claude Code also keeps
  your memory notes under its path.
- `specs` holds the test cases in YAML files under `User Features/`. `platform` is the backend.
  The skills only run `git fetch` in these two clones and read `origin/develop`. Never work in them,
  and the skills never switch their branch.

### One worktree for each terminal

The rule is one terminal, one folder. Two sessions in the same folder mix their changes. Make one
worktree for each terminal that you want to run at the same time:

```bash
cd ~/Desktop/code_projects/web-apps
git fetch origin develop
git worktree add --detach ../web-apps-1 origin/develop
git worktree add --detach ../web-apps-2 origin/develop
```

Run `pnpm install` once in each worktree. The author uses Warp worktrees
(`~/.warp/worktrees/web-apps/<name>`). Any folder name works.

## 3. Connect the MCP servers

The skills need three MCP servers. They are the same in each tool. Only the format of the config
differs.

| Server | Needed for | Connection |
| --- | --- | --- |
| `youtrack` | every skill except `/prs` | `https://welley.youtrack.cloud/mcp`, header `Authorization: Bearer <your token>` |
| `playwright` | browser checks and videos | `npx @playwright/mcp@latest --caps=devtools` |
| `figma` | `/feature` and `/gaps` | `https://mcp.figma.com/mcp`, log in once |

- **YouTrack token:** in YouTrack, open your profile, then **Account Security** → **New token**.
  Give it the YouTrack scope and copy the token. Your YouTrack login (for example `jane.doe`) is on
  the same profile page. You need it in step 5.
- **Playwright:** `--caps=devtools` is needed for the video recording. Without it, the skills check
  in the browser but record nothing. The skills log in by themselves with `wf login` and the
  accounts of step 6, so you never log in for them and Playwright needs no `--secrets`.
- Restart the tool, or start a new session, after a change of the MCP config.

### Claude Code

Add the servers with the user scope, so that every worktree has them:

```bash
claude mcp add --transport http --scope user youtrack https://welley.youtrack.cloud/mcp \
  --header "Authorization: Bearer <your token>"
claude mcp add --scope user playwright -- npx @playwright/mcp@latest --caps=devtools
claude mcp add --transport http --scope user figma https://mcp.figma.com/mcp
```

Instead of the last line, you can install the Figma plugin (`/plugin`, then
`figma@claude-plugins-official`). Then open `/mcp`, log in to Figma, and check that the three
servers are connected.

### Codex

Add this to `~/.codex/config.toml`. Change `<you>` to your user folder name.

```toml
[mcp_servers.youtrack]
url = "https://welley.youtrack.cloud/mcp"
bearer_token_env_var = "YOUTRACK_TOKEN"

[mcp_servers.playwright]
command = "npx"
args = ["@playwright/mcp@latest", "--caps=devtools"]

[mcp_servers.figma]
url = "https://mcp.figma.com/mcp"

[sandbox_workspace_write]
network_access = true
writable_roots = [
  "/Users/<you>/.claude-dev-workflow",
  "/Users/<you>/Desktop/code_projects/web-apps",
  "/Users/<you>/Desktop/code_projects/specs",
  "/Users/<you>/Desktop/code_projects/platform",
  "/Users/<you>/Desktop/qa-recordings",
]
```

- Put the token in your shell profile: `export YOUTRACK_TOKEN="<your token>"`.
- Run `codex mcp login figma` to log in to Figma, and `codex mcp list` to check the servers.
- The sandbox lines let the skills fetch and push, write the claims, fetch the specs and platform
  clones, write the commits of a worktree (they go into the `.git` folder of the main checkout) and
  save the videos. Without them, `wf`, `git fetch` and `gh` fail in the default sandbox.

### Antigravity

Add the servers to `~/.gemini/config/mcp_config.json`, and make the file private with
`chmod 600`, because it holds your token:

```json
{
  "mcpServers": {
    "youtrack": {
      "serverUrl": "https://welley.youtrack.cloud/mcp",
      "headers": { "Authorization": "Bearer <your token>" }
    },
    "playwright": {
      "command": "npx",
      "args": ["@playwright/mcp@latest", "--caps=devtools"]
    },
    "figma": {
      "serverUrl": "https://mcp.figma.com/mcp"
    }
  }
}
```

- Log in to Figma when Antigravity asks. If your version cannot log in to a remote server, leave
  Figma out: `/feature` then works from the ticket and the spec, and reports that it could not read
  the design.
- In the agent settings, allow terminal commands for the workspace, or approve them when the agent
  asks. The skills run many `git`, `gh` and `wf` commands.

## 4. Get the workflow repository

```bash
gh repo clone RomanPidkostelnyi/claude-dev-workflow ~/Desktop/code_projects/claude-dev-workflow
cd ~/Desktop/code_projects/claude-dev-workflow
cp web-apps/project.md project.md
cp config.example.env config.env
```

`web-apps/project.md` already has the facts of web-apps: the verify commands, the code rules, the
local app runner, the servers, the e2e conventions, the map of the platform repository, and the
checks and commit rules of platform and specs PRs ("Backend changes" and "Specs changes"). Read its
"Code rules". One rule there ("No comment, except `TODO`") is a personal rule of the author. Remove
it if you follow the "Comments" rule of the root `AGENTS.md`.

## 5. Fill in `config.env`

Replace the whole file with this. Change the lines marked `<…>` to your own values.

```bash
AGENT_TOOLS="claude"

GITHUB_LOGIN="<your GitHub login>"
BRANCH_PREFIX="<your GitHub login>"

APP_GITHUB="Welley-Social/web-apps"
APP_REPO_DIR="~/Desktop/code_projects/web-apps"
BASE_BRANCH="develop"
SOURCE_DIRS="apps packages"

SPECS_DIR="~/Desktop/code_projects/specs"
SPECS_GITHUB="Welley-Social/specs"
SPECS_CASES_DIR="User Features"

BACKEND_DIR="~/Desktop/code_projects/platform"
BACKEND_GITHUB="Welley-Social/platform"
OTHER_PR_REPOS="backend specs"

TICKET_PREFIX="WLSY"
TRACKER_URL="https://youtrack.welley.com"
TRACKER_LOGIN="<your YouTrack login>"
FEATURE_FIELD="Feature scope"
STAGE_FIELD="Stage"
STAGE_TODO="To Do"
STAGE_IN_PROGRESS="Developing"
STAGE_TESTING="Testing"
STAGE_BLOCKED="Blocked"
STAGE_RELEASED="Released"

QA_BOT_NAME="Bugsy"
QA_BOT_LOGIN="bugsy-welley"
QA_BOT_STATUS_HEADING="### Bugsy code review"
QA_FAIL_TEXT="Still reproduces"
IGNORED_CHECKS="platform dependency"

E2E_TAG="qa-e2e-task"
E2E_TESTS_DIR="e2e/tests/ui"

DEFAULT_SERVER="test"
USER_PORTS="3000 3001"
RECORDINGS_DIR="~/Desktop/qa-recordings"
MEMORY_DIR="<Claude Code: ~/.claude/projects/<memory folder>/memory, else empty>"

ACCOUNTS_FILE="~/Desktop/code_projects/web-apps/e2e/.env"
DEFAULT_ACCOUNT="USER4"
LOGIN_URL="https://test.allroads.social/api/v1/accounts/authenticate/email"
LOGIN_FIELDS="login password"
LOGIN_TOKEN_FIELD="sessionKey,token.sessionKey"
LOGIN_CHECK_URL="https://test.allroads.social/api/v1/accounts/profile"
LOGIN_COOKIE="auth_token"
```

| Value | Where it comes from |
| --- | --- |
| `AGENT_TOOLS` | The tools that you use, space separated: `claude`, `codex`, `antigravity`. For example `"claude codex"`. The install puts the skills in the skill folder of each one. |
| `GITHUB_LOGIN`, `BRANCH_PREFIX` | Your GitHub login. The team names branches `<login>/WLSY-<n>`. |
| `TRACKER_LOGIN` | Your YouTrack login from step 3. The `for:` queries find your tickets with it. |
| `APP_REPO_DIR`, `SPECS_DIR`, `BACKEND_DIR` | The paths of step 2. |
| `USER_PORTS` | The ports of your own `pnpm run local-apps`. The skills never touch them and take their own pairs from 3170. |
| `MEMORY_DIR` | Claude Code only. Leave it empty for Codex and Antigravity. The folder is the path of the main checkout with each character that is not a letter or a digit changed to `-`. For `/Users/jdoe/Desktop/code_projects/web-apps`, the folder is `-Users-jdoe-Desktop-code-projects-web-apps`. Run `ls ~/.claude/projects/` after your first Claude Code session in `web-apps` to see it. |
| `OTHER_PR_REPOS` | `"backend specs"` lets `/prs`, `--watch` and `/triage` also look after your open PRs in `platform` and `specs`, and turns on `/work --blocked`. Make it empty if you only work in web-apps. |
| `IGNORED_CHECKS` | The `platform dependency` check waits for a platform PR. A merge of `develop` cannot fix it, so `/prs` does not merge for it. |
| `ACCOUNTS_FILE` | The `e2e/.env` of your main checkout. Change the path if your main checkout is in another folder. The `LOGIN_…` values are the same for everybody. |

The other values are the same for everybody in the team.

## 6. Test accounts

The browser checks and `/e2e` use the same accounts: `e2e/.env` of the main checkout. Get the file
from the team (the format is in `e2e/.env.example`) and put it in the main checkout. The skills copy
it into a worktree when e2e needs it.

The skills never read the passwords. `wf login` reads the file, logs in through the API of the
`test` server, and keeps the token in `~/.claude-dev-workflow/state/`, a file that only you can read.
All terminals share this token, so they do not log out each other. The accounts exist only on
`test`. On another server, the cases that need a login are Not checked. The "Test accounts" section
of `web-apps/project.md` says which account a case uses.

## 7. Install

```bash
cd ~/Desktop/code_projects/claude-dev-workflow
./install.sh
```

If you already have skills named `work`, `feature`, `prs`, `gaps`, `triage` or `e2e`, the install
stops. Run `./install.sh --force` to move them to `~/.claude-dev-workflow/backup/` first.

## 8. Check that it works

```bash
~/.claude-dev-workflow/bin/wf sync
~/.claude-dev-workflow/bin/cases page "User Features/Direct messages/Conversations list"
python3 ~/.claude-dev-workflow/tests/test_tools.py
bash ~/.claude-dev-workflow/tests/test_wf.sh
```

- `wf sync` prints three lines: `app`, `specs` and `backend`, each with a commit and a path.
- `cases page` prints test cases such as `C106720`, and says how many iOS or Android cases it hid.
- The two test files end with `failed 0`.

Then open your tool in a worktree and run `/triage` (in Codex: `$triage`). It only reads, so it is a safe first run. It
must list your To Do tickets in batches.

## 9. Daily use

A typical day with five terminals, each in its own worktree. In Codex, type `$` instead of `/`:

| Terminal | Command |
| --- | --- |
| 1 | `/work --returned`, then `/work`, then `/work --blocked` |
| 2 | `/prs --watch` |
| 3 | `/triage developing`, then `/gaps` or `/e2e` |
| 4 | `/feature WLSY-… <figma link>` |
| 5 | `/feature WLSY-… <figma link>` |

- A terminal that waits for you writes a line to `~/.claude-dev-workflow/needs-you.md` and shows a
  macOS notification.
- Each run writes a report to `~/.claude-dev-workflow/runs/`.
- Videos go to `~/Desktop/qa-recordings/<branch>/`. The GitHub CLI cannot upload a video, so drag
  the files into the PR.
- `/work` sends data-bridge tickets to `/bridge-ticket`. That skill is part of the web-apps
  repository, so it is there in every worktree.
- `wf list` shows which terminal works on which ticket.
- `/prs` names a platform PR `platform#4066` and a specs PR `specs#1034`. It works on them in
  worktrees under `~/.claude-dev-workflow/worktrees/`. The platform tests need Docker. Without
  Docker, CI runs them, and the report says so.
- `/work --blocked` makes a small platform change for a blocked ticket in a platform draft PR. It
  then builds web-apps on the schema of that PR (`OPENAPI_SCHEMA_FILE`) and opens the web-apps draft
  PR with the `Openapi-Schema-PR:` trailer. At most 2 platform drafts wait.

At the end of a run, a skill can propose changes to the skill files. They go into the installed
files and into your clone of this repository. Review the diff in the clone and commit it, or open a
PR, so that the team gets the change too.

## 10. Move from the old personal skills

Only for a machine with the older personal setup in `~/.welley-workflow`. Finish or stop every
running session first, because their claims stay in the old folder.

```bash
cp ~/.welley-workflow/runs/*.md ~/.claude-dev-workflow/runs/
```

- The copied run files keep the `## Patterns` history, so the skill updates still count the old
  runs.
- `./install.sh --force` moves the old `work`, `feature`, `prs`, `gaps`, `triage` and `e2e` skills to
  the backup folder.
- The older skills (`current-work`, `current-work-verified`, `tickets-work`, `developing-work`,
  `developing-triage`, `analyze-backlog`, `resolve-pr-comments`, `test-open-prs`, `backend-gaps`,
  `backend-gaps-short`, `pr-gaps`, `add-e2e`, `add-e2e-all`) are replaced. Delete them from
  `~/.claude/skills/` when you no longer need them.
- `match-prs --authors roman-bugsy` is now `match-prs --authors me-bot`.
