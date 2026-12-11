# Resolve: comments, conflicts and builds

This file is the procedure of the main session. The agents read `briefs.md`.

Run `wf sync` once. `collect.sh` fetches the PR branches. Run it inside `wf slot fetch --`.

## 1. Collect

Write down the start time for the acknowledge steps: `date -u +%Y-%m-%dT%H:%M:%SZ`.

Run the collector from the repository root. It fetches `{{BASE_BRANCH}}`, the PR branches and their
base branches, so do not fetch again.

```bash
bash ~/.claude-dev-workflow/skills/prs/collect.sh <scratchpad>/pr-comments [--fix-tests] [PRs]
```

Without PRs, it uses each open PR of the user in the app repository and in each repository of
`OTHER_PR_REPOS` of `config.env`, also the drafts. Name a PR of the app repository as `5740`, and a
PR of another repository as `<repository name>#<n>`, for example `api#4066`. Each output line
starts with this name, and this skill calls it `<PR>`. For a draft that the user did not name, only
the conflict, the build and (with `--fix-tests`) a current test result count. It writes one JSON
file for each PR (`pr-<n>.json`, or `<repository name>-pr-<n>.json`) and prints one line for each
PR:

- `threads`: the unresolved review threads where the last comment is not by the user.
- `general`: the review bodies and the conversation comments of other persons that are newer than
  the last comment of the user on the PR. A bot status comment (`QA_BOT_STATUS_HEADING` of
  `config.env`) is not in this list.
- `mergeable`: `CONFLICTING` when the PR has merge conflicts with its base branch. If the value is
  `UNKNOWN`, read it again with `gh pr view <n> --json mergeable`.
- `build`: the state of the checks on the PR head (`SUCCESS`, `FAILURE`, `ERROR`, `PENDING` or
  `NONE`). `failed` names the checks that failed. The JSON file has their links.
- `local`: the local work of the user on the PR branch that is not on origin. `ahead:<n>` is local
  commits. `dirty:<path>` is a worktree with changes that are not committed.
- `tests`: the test result in `{{RECORDINGS_DIR}}/<branch without {{BRANCH_PREFIX}}/>/result.md`.
  `current:<path>` is a Pass or Fail result of the head of the PR. `old:<sha>` is a result of an
  earlier commit. `none` is no Pass or Fail result. `off` is a run without `--fix-tests`, and each
  PR of another repository.

The first line has `old_tests`: the draft PRs that are not in the run because their test result is
old.

Do not read the JSON files. The comments are long, and the agents read them.

Remove the excluded PRs. Then find out if each PR needs a merge of its base branch. The PR needs the
merge when one of these conditions is true:

- `mergeable=CONFLICTING`.
- `build` is `FAILURE` or `ERROR`, and `failed` names a check that `IGNORED_CHECKS` of `config.env`
  does not list. A listed check waits for something outside the PR, and a merge does not change it.

The CI logs are not available to the agents. The base branch often has the fix of a failed build
already, and the fixer checks the merged PR locally.

Read the `result.md` of each PR with `tests=current`. The PR has test problems if the file has a
failed check, or a note about something that looks wrong in the app, in the PR text or in the PR
code. A note about the test tools, the fake data, the cleanup, the console of other code, or a check
that was not done is not a test problem. A merge conflict is not a test problem, because
`mergeable` has it.

An `old` result is never used, because a newer commit can have the fix. Report the PR, and say that
`/prs --test <n>` makes a new result.

Then sort each PR into one of these results:

| Condition                                       | Result                                                    |
| ----------------------------------------------- | --------------------------------------------------------- |
| `local` is not `none`                           | Skip: local work is not pushed. Name the state and path.  |
| Taken: `wf take <run> --branch <branch>` gives exit code 3 | Skip: another terminal works on it. Give the line. |
| PR of another repository, and `wf check {{TICKET_PREFIX}}-<n>` of its ticket gives exit code 3 | Skip: another terminal works on the ticket, maybe on its app PR. Give the line. |
| `threads=0`, `general=0`, no merge is needed and no test problems | Skip: no open comments, no conflict, no test problems, and the build passes. |
| Draft that the user did not name, no merge is needed and no test problems | Skip: draft. |
| `more_threads=true`                             | Run, and say in the report that the list can be partial.  |
| All other PRs                                   | Run.                                                      |

Do not touch a PR that has local work. A new push can conflict with the work of the user. This rule
also applies to a PR that needs a merge. The only exception is `/prs here` (`here.md`).

Write `~/.claude-dev-workflow/runs/<run>.md` with the arguments, the collector output, and the
result of each PR. Update the file after each step. If the context was compacted, read this file,
this skill file and `briefs.md` again before you continue.

Tell the user in one line which PRs run, which of them get a merge of the base branch, which of them
have test problems, and which PRs are skipped. Then continue at once.

## 2. Start the fixers

For a PR of another repository, make its worktree first, in the main session. `<clone>` is `clone`
in the comments file. If the path exists, add `-<MMDD-HHMM>` to it.

```bash
git -C <clone> worktree add --detach ~/.claude-dev-workflow/worktrees/<repository name>/prs-<n> origin/<branch>
```

Start one fixer for each PR with the result "Run", named `Fix comments <PR>`. For a PR of the app
repository, it is a fresh agent in its own worktree (`agents.md`). For a PR of another repository,
it is a fresh agent without its own worktree, because it uses the worktree that you made. The
prompt:

  > Read `~/.claude-dev-workflow/skills/prs/briefs.md`, the sections "Rules for all agents" and "Fixer agent",
  > and follow them.
  > PR: `<PR>`. Branch: `<branch>`. Base: `<base>`. Comments file: `<path of the JSON file of the PR>`.
  > Merge base: `<yes or no>`. Reason: `<mergeable=CONFLICTING, build=FAILURE (<failed checks>), or none>`.
  > Test result: `<path of result.md if the PR has test problems, or none>`.
  > Specs: `<specs commit>`. Backend: `<backend commit>`. Draft: `<yes or no>`. For a draft that the
  > user did not name, ignore `threads` and `general`.

  For a PR of another repository, add this line to the prompt:

  > Repo: `<repo of the comments file>`. Worktree: `<the path of the worktree that you made>`.

Start at most N fixers at the same time. A slot stays busy until the fixer reports the end of its
PR. When a slot is free, start the next PR. Write the ID or name of each fixer in the status file,
because a message to the agent needs it.

## 3. Review each PR

When a fixer reports `Ready for review` or `Replies only`:

1. Start one reviewer: a fresh agent in this folder, named `Review comments <PR>`, with this
   prompt:

   > Read `~/.claude-dev-workflow/skills/prs/briefs.md`, the sections "Rules for all agents" and "Reviewer
   > agent", and follow them.
   > Worktree: `<path>`. PR: `<PR>`. Base: `<base>`. PR head before the fixes: `<head>`.
   > Merge commit: `<the SHA from the report of the fixer, or none>`.
   > Comments file: `<path of the JSON file of the PR>`. Test result: `<the same path or none>`.
   > Report of the fixer: `<the report of the fixer, without changes>`

   For a PR of another repository, add the `Repo:` line of the fixer prompt.

2. When the reviewer reports, send the findings to the fixer ("Message an agent" in `agents.md`):

   > Review of `<PR>`. Your worktree is `<path>`. Run every command there.
   > Findings: `<the findings without changes, or "No findings">`
   > Follow "After the review" in the "Fixer agent" section.

If the fixer reports `Merge only` (a merge without conflicts, the local checks pass, and no item
needs a change or a reply), do not start a reviewer. Send the fixer the message of step 2 with the
findings "No findings".

If the fixer reports `Nothing to do` (each item is "No action", "Decision" or "Too big", and no
merge was made), do not start a reviewer. Write the result in the status file.

Review each PR when its fixer is ready. Do not wait for the other PRs.

## 4. After the push

When the fixer reports the end of its PR:

1. Write the commit, the result table and the reply links in the status file.
2. If the fixer reports `Push rejected`, someone pushed to the branch after the collection. Run
   `git fetch origin <branch>`, or `git -C <clone> fetch origin <branch>` for a PR of another
   repository. Then send the fixer this message:

   > `origin/<branch>` is fetched. Run `git rebase --rebase-merges origin/<branch>` in your
   > worktree. Do the Verify steps again, then continue at step 2 of "After the review".

   `--rebase-merges` keeps the merge commit of the base branch. If the rebase has conflicts, the
   fixer stops. Keep its worktree, and report it to the user.
3. Run `wf release <run> --branch <branch>`, and `watch-prs ack <PR> --until <start time>`, so that
   a watch does not start the same items again.
4. Remove the worktree of the PR when the push is done. The commit stays on origin.

   ```bash
   git worktree remove --force <path>
   ```

   For a PR of another repository, run `git -C <clone> worktree remove <path>`, without `--force`.
   If git refuses because the worktree has changes, keep it and report it.

   Follow "Own worktree" in `agents.md`. Try a locked worktree again at the end, and report the
   worktrees that stay locked.

If an agent stops with a usage limit (HTTP 429), its work stays in its worktree. Do not start a new
agent. After the reset, send the same agent a message to continue.

## 5. Check and report

When all fixers end, run the collector again for the PRs of this run, without `--fix-tests`, into
`<scratchpad>/pr-comments-after`. Each thread that got a reply must be gone from `threads`, because
the reply of the user is now its last comment. Only the threads with the verdicts Decision, Too big
and No action stay. A new item in `general` is usually a new bot review of the pushed commit. Each
merged PR must show `mergeable=MERGEABLE`. Its `build` is `PENDING` until CI ends, so report the
state and do not wait. Report each difference, and do not start a second round.

Then report this table:

```markdown
| PR | Items | Fixed | Not valid | Answered | Needs you | Merge | Commit | Result |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [#5373](<url>) | 2 | 1 | 0 | 1 | 0 | – | `abc1234` | Pushed, 1 thread resolved |
| [#5401](<url>) | 0 | – | – | – | – | 3 conflicts | `def5678` | Pushed, build pending |
| [#5324](<url>) | 0 | – | – | – | – | – | – | Skipped: local work not pushed (ahead:40) |
| [api#4066](<url>) | 2 | 2 | 0 | 0 | 0 | clean | `0a1b2c3` | Pushed, CI runs the tests |
```

"Fixed" counts Valid, Partly valid and Already fixed, also the build items `B1`, `B2` … and the
test items `Q1`, `Q2` …. "Answered" counts Question. "Needs you" counts Decision and Too big.
"Merge" is `–` (no merge), `clean`, `<n> conflicts` or `aborted`.

Then give these lists. Remove a list that has no content.

- **Merge conflicts that need you:** the PR, the files, and the reason of the fixer.
- **Build failures that stay:** the PR, the check, and if it also fails on the base branch.
- **Test problems:** for each test item, the PR, the problem, the verdict, and the commit or the
  reason. Say that the fixes were not tested in the browser again, and give the command
  `/prs --test <PR numbers with a new commit>`.
- **Old test results:** the PRs with `tests=old` and the PRs in `old_tests`.
- **Needs your decision:** the link to the comment, the question, and the options.
- **Too big or out of scope:** the link to the comment, and the reason.
- **Not valid, left open:** the link to the comment, and the reason in one line.
- **Dismissed review findings:** one line for each, with the reason of the fixer.
- **Skipped PRs** and **Excluded PRs.**

Do not create a ticket, change a ticket, approve or dismiss a review, or change the draft state of a
PR.
