# Watch

1. Say in one line that the watch starts, and which PRs are open.
2. Start this from the repository folder. Run it in the background when your tool wakes you up at
   its end, else in the foreground ("Background wait" in `agents.md`):

   ```bash
   ~/.claude-dev-workflow/bin/watch-prs wait --minutes 30
   ```

   It checks now and then every 30 minutes. It uses no tokens and ends only when a PR has something
   new. Do not poll it and do not schedule other wake-ups.
3. When it ends, each line is the PR (`#<n>` for the app repository, else `<repository name>#<n>`),
   `run` or `list`, the branch, what is new, and the people who wrote. The watch checks the open PRs
   of the user in the app repository and in each repository of `OTHER_PR_REPOS`.
   - `run`: do `resolve.md` for these PRs together.
   - `list`: the PR had 2 bot rounds. Do not fix. Put it in the report under "Bot comments left"
     and run `watch-prs ack <PR>`, with the PR as the line names it.
4. After `resolve.md`, run `watch-prs ack <PR> --until <start time of the collection>` for **each**
   PR of the wake-up, also the skipped ones and the ones with Decision, Too big or No action. Then
   they start nothing again. Exceptions: a PR that was taken by another terminal, has local work, or
   whose push was rejected. Do not acknowledge these. Name them, and add `--later` to the next
   start, so that the next check is 30 minutes later.
5. If something needs the user, run `wf need "PR <PR>: <question>"`.
6. Start step 2 again. Print one short table per wake-up, not the full report.

Rules: a conflict or a failed build starts one run for each head commit. Never merge the base
branch only because it moved. If three wake-ups in a row change nothing, stop the watch and say
why. The user stops it with "stop watching" or by closing the session.
