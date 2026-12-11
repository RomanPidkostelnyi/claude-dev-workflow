# Shared rules

Every skill and every agent of `/work`, `/feature`, `/prs`, `/e2e`, `/triage` and `/gaps` obeys
these rules. The tools are in `~/.claude-dev-workflow/bin/`. The values of this setup are in
`~/.claude-dev-workflow/config.env`, and the rules of the repository are in `project.md` next to
this file. `agents.md` next to this file says how to start agents, review and wait in your tool
(Claude Code, Codex or Antigravity). Read it once at the start.

## Sources

- Repository rules: the instruction files of the repository (`AGENTS.md`, `CLAUDE.md`,
  `GEMINI.md`) at the root and next to the code, your personal rules ("Personal rules" in
  `agents.md`), and `project.md`.
- The memory notes of the user: the folder `MEMORY_DIR` of `~/.claude-dev-workflow/config.env`.
  If it is empty, there are no notes. Find the notes of a ticket with
  `grep -l "{{TICKET_PREFIX}}-<n>" <dir>/*.md`. A note holds the decisions of the user, and a
  decision wins over a QA scenario. A note shows one day, so confirm it in the code. Never name a
  memory note in a reply or a PR.
- Specs and backend: read the local clones at the commits that `wf sync` printed. Use
  `git -C <clone> grep <text> <commit>` and `git -C <clone> show <commit>:<path>`. Never switch,
  pull or edit these clones. Use no GitHub or server request for what a clone can answer. Local
  code does not show what a server runs, so the browser check stays.
- A change of backend or specs code goes into a separate worktree of the clone, under
  `~/.claude-dev-workflow/worktrees/`: `git -C <clone> worktree add <path> <ref>`. `/work --blocked`
  and `/prs` do this. The clone itself stays as it is.
- Only the main session runs `wf sync` or `git fetch`. An agent uses `origin/{{BASE_BRANCH}}` as it is.
- Read the documents that `project.md` names for the area of the change.

## Code

- Obey the code rules of `project.md` and of the repository instruction files.
- Search for existing hooks, components and utils first. Make the smallest change. Keep the file
  count low. Add no UI or behaviour that the ticket and the spec do not ask for: report it as a
  suggestion.
- A logic fix needs a unit test that fails without the fix. A new test file obeys the test file
  rules of the repository.
- Build test data in the shape of the real API answer: check the field in the generated API client
  or in a real response. If a mock fixes a loading or error state, make it settable and test those
  states.
- Change a repository instruction file only where a paragraph describes behaviour that the fix
  changes.

## Git and GitHub

- Branch from `origin/{{BASE_BRANCH}}`, target `{{BASE_BRANCH}}`. Never force push. Never `git add -A`.
- Never use `git stash`, `git reset --hard` or `git clean`. See "Give up" in `ship.md`.
- Never stage a `.env` file, the lockfile (unless a dependency changed), or a file that the
  "Never stage" list of `project.md` names.
- Draft PRs only. Never mark a PR ready, approve or dismiss a review, or close a PR.
- No bare `@login` in a comment. Keep each block of a PR body that a bot generates as it is.
- End commits and PR bodies with the attribution lines that your tool or your instructions give,
  if any.

## Terminals

- One terminal, one folder. Before the first change, `git status --porcelain` must be empty. If it
  is not, stop and report. Never clean it.
- Choose a run ID at the start: `<skill>-<MMDD-HHMM>-<folder>`. Claim before any change:
  `wf take <run> --tickets "{{TICKET_PREFIX}}-1, {{TICKET_PREFIX}}-2" --branch <branch>`. Exit code 3
  means taken: skip it and report the line. Claim again, or `wf check`, right before each unit.
- `wf release <run> --tickets …` after the PR or the give-up, and `wf release <run>` at the end.
  Never release the claim of another run. Only the user does that.
- Run installs, type checks, unit tests and builds inside a slot: `wf slot heavy -- <command>`. Use
  the Bash timeout 600000. Exit code 3 means that no slot was free: run it again. E2e runs use
  `wf slot e2e -- <command>`.
- If the shell is zsh, write `"${C}:path"`, never `$C:path`. Pass a file list through `xargs -r`,
  not as a variable. macOS bash has no `mapfile`.
- Ports {{USER_PORTS}} belong to the user. Get a pair with `wf ports <run>`. Release it with
  `wf release <run> --ports`. Kill only your own runner PID and the listeners on your own pair.
  Never kill processes by a name pattern, and never run a command that stops all local apps.
- If an agent stops with a usage limit (HTTP 429), resume the same agent after the reset. Its claim
  stays.
- When you need the user, also run `wf need "<one short sentence>"`.

## Agents

Reading, sorting, searching and triage agents are reading agents: they use a cheaper model. Fixers,
reviewers and verifiers use the model of the session. A reviewer is always a fresh agent, never a
fork or a clone of the session, and never gets the reasons of the author. If your tool has no
subagents, follow "No subagents" in `agents.md`.

## Reports

- Write one file for each run: `~/.claude-dev-workflow/runs/<run>.md`. Update it after each step:
  the arguments, the units, the agent IDs, the results. After a compaction, read it and the skill
  files again. Do not write a run note in the memory folder.
- Write for people in plain, short sentences. Code, PR and tracker text obeys the writing rules of
  the repository instruction files. Name the specs and backend commits that you used.
- Say what was not tested, and why.

## Skill updates

The skills learn from their runs. A skill never changes a skill file on its own. It proposes the
change, and the user decides.

### Watch

The main session does this, also with the reports of its agents. Write down each problem that a
rule in a skill file can prevent next time:

- A reviewer finding that the author fixed. The reviewer can be an agent, a review command, a bot
  or a person.
- A PR review comment that states a general rule.
- A correction from the user in this session.
- A check that failed for a cause that no skill file names: `verify.md`, the browser, the conflict
  check, a tool or the server.
- A step of a skill file that was wrong, missing or not clear.

Put each problem on one line in a `## Patterns` section. Keep this section at the end of the run
file.

`- <the type of problem, in general words> — <evidence: PR link, file:line or comment link>`

Write the type, not the single case: "a new explanatory comment in the code", not "a comment in
`useRoomDraft.ts`".

### Count

At the end of the run, read the patterns of all runs, oldest first:

```bash
awk 'FNR==1{p=0} /^## Patterns/{p=1; print "# " FILENAME; next} /^## /{p=0} p' $(ls -tr ~/.claude-dev-workflow/runs/*.md)
```

Two lines are the same pattern when one rule prevents both. A pattern becomes a proposal when one
of these is true:

- It shows two or more times, in this run or in earlier runs.
- A human reviewer or the user stated it as a general rule.

Skip a pattern that has a `Decided: … rejected` line. After `Decided: … applied`, count only the
lines that came later: they show that the new rule does not work yet. If a skill file or a rule of
"Sources" already says it and the run still broke it, propose a check that catches it, for example
a step in `verify.md` or a question in `review.md`.

### Propose

End the report with a **Skill updates** list. Leave it out when it is empty. Give each proposal a
number and:

- the pattern, how many times it showed, and the evidence links;
- the file to change: a skill file, a shared doc in `~/.claude-dev-workflow/docs/`, or
  `project.md`;
- the exact lines to add or change, as a short diff in the style of that file.

Then ask: "Apply which skill updates?". Change nothing before the user answers. Then edit only the
items that the user chose, and add one line for each answered item under `## Patterns`:
`Decided: <pattern> — applied in <file>` or `Decided: <pattern> — rejected`. `/gaps` and `/triage`
can make these edits too, because a skill file is not code of the repository.

The installed files are copies, one for each tool. Make each chosen change in the source in
`{{WORKFLOW_REPO_DIR}}`: `skills/<skill>/`, `kit/docs/` or `project.md`. The source files have
placeholders in double braces where the installed files have the values of `config.env`. Keep these
placeholders. Then run `{{WORKFLOW_REPO_DIR}}/install.sh`. It updates the copies of every tool. Do
not commit in the source: the user reviews and commits the change.
