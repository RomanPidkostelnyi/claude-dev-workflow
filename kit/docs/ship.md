# Ship

## Conflict check, before the review

1. `gh pr list --state open --limit 500 --json number,title,headRefName,body,author,url,files > <scratchpad>/open-prs.json`
2. Make a temporary local commit: `git add <touched files>`, `git commit -q -m "tmp: conflict check"`.
   Never push it.

   ```bash
   git diff --name-only HEAD~1 \
     | grep -vE '(^|/)locales/.*\.json$|(^|/)(pnpm-lock\.yaml|package-lock\.json|yarn\.lock)$' > <scratchpad>/fix-files.txt
   jq -r --rawfile f <scratchpad>/fix-files.txt '
     ($f | split("\n") | map(select(length > 0))) as $mine
     | .[] | select([.files[].path] | any(. as $p | $mine | index($p)))
     | "\(.number) \(.author.login) \(.headRefName)"' <scratchpad>/open-prs.json
   ```

3. For each PR in the list, except the one that the unit continues in:
   `git fetch -q origin pull/<n>/head`, then
   `git merge-tree --write-tree --name-only --no-messages HEAD FETCH_HEAD`. Exit code 1 is a conflict.
   A conflict only in translation files or the lockfile does not count.
4. Result:
   - None, or only with PRs of other people: `git reset --soft HEAD~1`. Record each conflict.
   - With a PR of the user, on a branch off `{{BASE_BRANCH}}`: use the PR of the user with the most
     conflicted files. `git fetch -q origin <head>`,
     `git rebase --onto origin/<head> origin/{{BASE_BRANCH}}`. Keep the code of that PR and put the
     fix on top. If that would change what that PR does, `git rebase --abort` and record the
     conflict. After a good rebase, `git reset --soft HEAD~1`, `verify.md` again, and the base of
     the new PR is `<head>`.
   - A unit that continues in a PR of the user never moves. Record the conflict.

## Commit and push

`git add <files>`, `git commit`, `git push -u origin <branch>`. Title:
`{{TICKET_PREFIX}}-<lead>, <n2>: <what changes, imperative>`. Body: one line for each ticket: what
was wrong, what changed.

## Draft PR

`gh pr create --draft --base <{{BASE_BRANCH}} or head> --title "<commit title>" --body-file -`, body
through stdin. Follow the PR message rules of the repository instruction files, if they have any:

- Two to five plain sentences. Then
  `Fixes [{{TICKET_PREFIX}}-n]({{TRACKER_URL}}/issue/{{TICKET_PREFIX}}-n).` for each ticket, or
  `Part of …` when something is left. For a stacked PR: "This PR sits on top of #n, because both
  change <area>. Merge #n first." Name each basic flow case that is Not proven or Not checked.
- `---`, then `## Details`: cause, mechanism, tests, what was left out. Then:

```markdown
### Test cases

Specs `<commit>`, backend `<commit>`. <n> cases left out.

| Case | Text | Result | How | Video |
| --- | --- | --- | --- | --- |

### Checks

- Conflict check: <no conflicts | on top of #n (files) | conflicts left with #m by <author> (files)>
- Review: <kind>: <no findings | applied; dismissed with the reasons>
- Browser: server `<server>`, apps `<apps>`, console <clean | errors>, mocks <none | which>
  (or "not needed: <reason>" or "not done: <reason>")

### How to test

<the steps that a person does, in order>
```

The tickets stay in {{STAGE_IN_PROGRESS}}.

## Continue in a PR of the user

`git fetch origin <head>`, `git checkout <head>`, `git pull --ff-only`. If that fails, the local
branch has commits that origin does not have: skip and report. Never reset it. If the branch is
checked out in another worktree, skip and report. Read the PR diff and find what is still missing.
If nothing, report "nothing left". Commit, `git push`, and add `### Follow-up: <what changed>` to
the PR body with `gh pr edit`. Do not change the draft state.

## Give up

1. `git add <your files>`, `git commit -m "wip: <ticket> <reason>"`,
   `git branch -m wip/<branch without {{BRANCH_PREFIX}}/>-<MMDD-HHMM>`,
   `git checkout --detach origin/{{BASE_BRANCH}}`. Never push it, reset or clean.
2. Move the tickets back to the {{STAGE_FIELD}} that they had before the run.
3. `wf release <run> --tickets …`. Report the reason and the `wip/` branch.
