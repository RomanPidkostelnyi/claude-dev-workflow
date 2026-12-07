# Set up the workflow for web-apps

This guide sets up the six skills for the Welley `web-apps` repository, the same way the author uses
them. It takes about 30 minutes. Read the main `README.md` first for what each command does.

The result:

- Three clones side by side: `web-apps`, `specs` and `platform`.
- One worktree of `web-apps` for each terminal.
- The YouTrack, Playwright and Figma MCP servers connected in Claude Code.
- The skills in `~/.claude/skills/` and the kit in `~/.claude-dev-workflow/`.

## 1. Tools

| Tool | Check | Install |
| --- | --- | --- |
| Claude Code | `claude --version` | https://claude.com/claude-code |
| GitHub CLI, logged in with access to `Welley-Social` | `gh auth status` | `brew install gh`, then `gh auth login` |
| git, python3, perl | `git --version; python3 --version; perl -v` | Xcode command line tools |
| jq | `jq --version` | `brew install jq` |
| pnpm (the version of the repository) | `pnpm --version` | `corepack enable` in the `web-apps` folder |

## 2. Repositories

Clone the three repositories side by side. The paths below are the ones of the author. Other paths
work, but then change them in `config.env` (step 5).

```bash
mkdir -p ~/Desktop/code_projects && cd ~/Desktop/code_projects
gh repo clone Welley-Social/web-apps
gh repo clone Welley-Social/specs
gh repo clone Welley-Social/platform
```

- `web-apps` is the main checkout. The skills copy `e2e/.env` from it, and Claude Code keeps your
  memory notes under its path.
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

Add them with the user scope, so that every worktree has them. Restart Claude Code after a change.

### YouTrack (needed by every skill except `/prs`)

1. In YouTrack, open your profile, then **Account Security** → **New token**. Give it the YouTrack
   scope and copy the token.
2. Add the server:

   ```bash
   claude mcp add --transport http --scope user youtrack https://welley.youtrack.cloud/mcp \
     --header "Authorization: Bearer <your token>"
   ```

3. Find your YouTrack login (for example `jane.doe`): it is on your profile page. You need it in
   step 5.

### Playwright (browser checks and videos)

```bash
claude mcp add --scope user playwright -- npx @playwright/mcp@latest --caps=devtools
```

- `--caps=devtools` is needed for the video recording. Without it, the skills check in the browser
  but record nothing. `claude mcp get playwright` must show it.
- Optional: add `--secrets ~/.claude-dev-workflow/accounts.env` at the end. Then the skills can log
  in with the test accounts of step 6 without ever seeing a password. Without it, you log in by hand
  once in each worktree when a skill asks. Playwright keeps one browser profile for each folder, so
  the login stays.

### Figma (for `/feature` and `/gaps`)

Install the Figma plugin in Claude Code (`/plugin`, then `figma@claude-plugins-official`), or add the
server:

```bash
claude mcp add --transport http --scope user figma https://mcp.figma.com/mcp
```

Then open `/mcp` in Claude Code and log in to Figma.

### Check

In Claude Code, `/mcp` shows `youtrack`, `playwright` and `figma` as connected.

## 4. Get the workflow repository

```bash
gh repo clone RomanPidkostelnyi/claude-dev-workflow ~/Desktop/code_projects/claude-dev-workflow
cd ~/Desktop/code_projects/claude-dev-workflow
cp web-apps/project.md project.md
cp config.example.env config.env
```

`web-apps/project.md` already has the facts of web-apps: the verify commands, the code rules, the
local app runner, the servers, the e2e conventions and the map of the platform repository. Read its
"Code rules". One rule there ("No comment, except `TODO`") is a personal rule of the author. Remove
it if you follow the "Comments" rule of the root `AGENTS.md`.

## 5. Fill in `config.env`

Replace the whole file with this. Change the lines marked `<…>` to your own values.

```bash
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

TICKET_PREFIX="WLSY"
TRACKER_URL="https://youtrack.welley.com"
TRACKER_LOGIN="<your YouTrack login>"
FEATURE_FIELD="Feature scope"
STAGE_FIELD="Stage"
STAGE_TODO="To Do"
STAGE_IN_PROGRESS="Developing"
STAGE_TESTING="Testing"
STAGE_BLOCKED="Blocked"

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
MEMORY_DIR="~/.claude/projects/<memory folder>/memory"
```

| Value | Where it comes from |
| --- | --- |
| `GITHUB_LOGIN`, `BRANCH_PREFIX` | Your GitHub login. The team names branches `<login>/WLSY-<n>`. |
| `TRACKER_LOGIN` | Your YouTrack login from step 3. The `for:` queries find your tickets with it. |
| `APP_REPO_DIR`, `SPECS_DIR`, `BACKEND_DIR` | The paths of step 2. |
| `USER_PORTS` | The ports of your own `pnpm run local-apps`. The skills never touch them and take their own pairs from 3170. |
| `MEMORY_DIR` | The path of the main checkout with each character that is not a letter or a digit changed to `-`. For `/Users/jdoe/Desktop/code_projects/web-apps`, the folder is `-Users-jdoe-Desktop-code-projects-web-apps`. Run `ls ~/.claude/projects/` after your first Claude Code session in `web-apps` to see it. |
| `IGNORED_CHECKS` | The `platform dependency` check waits for a platform PR. A merge of `develop` cannot fix it, so `/prs` does not merge for it. |

The other values are the same for everybody in the team.

## 6. Test accounts (optional)

The browser checks need accounts on the test servers. Make three accounts for each worktree: an
owner, a member and a second user. Write them to `~/.claude-dev-workflow/accounts.env` after the
install (step 7), and make the file private:

```bash
WEB_APPS_1_OWNER_LOGIN=…
WEB_APPS_1_OWNER_PASSWORD=…
WEB_APPS_1_MEMBER_LOGIN=…
WEB_APPS_1_MEMBER_PASSWORD=…
WEB_APPS_1_SECOND_LOGIN=…
WEB_APPS_1_SECOND_PASSWORD=…
```

```bash
chmod 600 ~/.claude-dev-workflow/accounts.env
```

The name starts with the worktree folder in capitals, with `_` for `-` (`web-apps-1` →
`WEB_APPS_1`). Each worktree uses only its own accounts, so two terminals never log out each other.
The skills read only the names, never the values.

For `/e2e`, get `e2e/.env` from the team (the format is in `e2e/.env.example`) and put it in the main
checkout. The skills copy it into a worktree when they need it.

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

Then open Claude Code in a worktree and run `/triage`. It only reads, so it is a safe first run. It
must list your To Do tickets in batches.

## 9. Daily use

A typical day with five terminals, each in its own worktree:

| Terminal | Command |
| --- | --- |
| 1 | `/work --returned`, then `/work` |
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

At the end of a run, a skill can propose changes to the skill files. They go into the installed
files and into your clone of this repository. Review the diff in the clone and commit it, or open a
PR, so that the team gets the change too.

## 10. Move from the old personal skills

Only for a machine with the older personal setup in `~/.welley-workflow`. Finish or stop every
running session first, because their claims stay in the old folder.

```bash
mv ~/.welley-workflow/accounts.env ~/.claude-dev-workflow/accounts.env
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
