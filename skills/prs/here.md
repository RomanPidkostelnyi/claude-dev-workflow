# Here: the PR of the current branch

1. Find the PR: `gh pr view --json number,state,headRefName,baseRefName,headRefOid,url`. No open
   PR: say so and stop. Run `wf sync`, then `wf take <run> --branch <branch>`. The folder can be the
   app repository, or a worktree of a repository in `OTHER_PR_REPOS`:
   `gh repo view --json name --jq .name`. The PR name `<PR>` is `<n>` for the app repository, else
   `<repository name>#<n>`.
2. Look at the local work: `git status --porcelain`, and `git log origin/<branch>..HEAD --oneline`
   after `wf slot fetch -- git fetch origin <branch> <base>`.
   - Uncommitted changes that this conversation did not make: show `git diff --stat` and the file
     list, and ask the user if they belong in this PR. Do nothing until the user answers. If the
     answer is no, stop, because a fix in the same folder would mix with them.
   - Local commits that are not pushed: name them in one line. They go out with the push.
   - `origin/<branch>` has commits that HEAD does not have: `git pull --ff-only`. If that fails,
     stop and report.
3. Write down `date -u +%Y-%m-%dT%H:%M:%SZ`. Collect:
   `wf slot fetch -- bash ~/.claude-dev-workflow/skills/prs/collect.sh <scratchpad>/pr-comments <PR>`.
4. Do the work of the "Fixer agent" in `briefs.md` yourself, in this folder and on this branch,
   without the `pwd` and detach steps. For a PR of another repository, also follow "PRs of other
   repositories" in `briefs.md`. Merge the base branch only when the PR has conflicts or a failed
   build, or when the user asked for it.
5. Start the reviewer of `resolve.md` step 3 when code changed, with the `Repo:` line for a PR of
   another repository. Apply the findings.
6. Push, reply, resolve threads, `watch-prs ack <PR> --until <start time of step 3>`,
   `wf release <run>`. Report the table of `resolve.md` for this PR.
