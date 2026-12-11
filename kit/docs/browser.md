# Browser check

Needed when the diff changes what a user sees or does. `--check auto` decides for each unit. If you
are not sure, it is needed. `--check full` always checks, `--check off` never does. If it is not
needed or cannot be done, write the reason in the PR and the report. Do not give up the unit.

Only one agent of a session uses the browser at a time. In one session, other units wait in a queue.

## Start the apps

1. Apps: each app that changed, plus each app where the ticket shows. Use the app names of the
   "Local apps" section of `project.md`. Server: `--server`, else `{{DEFAULT_SERVER}}`. Use only a
   server that `project.md` names.
2. Read the listeners on the ports of the user ({{USER_PORTS}}) and their folder
   (`lsof -a -p <pid> -d cwd`). If the runner of the user serves **this** folder, it already shows
   this branch: use its ports if its server and apps fit (`ps eww <pid>`), else ask the user once.
   Never start a second runner in the same folder.
3. Otherwise get a pair with `wf ports <run>` and start the apps with the "Start command" of
   `project.md` on that pair. Never pipe answers.

   ```bash
   nohup <start command with server, apps and ports> > <scratchpad>/<unit>-local-apps.log 2>&1 &
   echo $!
   ```

4. Before the start, check again that nobody listens on the pair, because a runner can kill
   listeners. Wait up to 5 minutes until the ports listen ("Background wait" in `agents.md`). If an app does
   not compile, read the log and go back to the fix.

## Log in

Read `accounts.md`. If a case needs an account that is not there, its result is Not checked. With
`--video` or `--check full`, ask the user to log in once on `http://localhost:<host port>`, and run
`wf need`.

Check the login before the first unit. Read the flags of the Playwright MCP:
`ps -o command= -p <playwright-mcp pid>`. If `--secrets` is missing, the login by name cannot work.
Then run `wf need` and ask the user at once to log in in the browser window that Playwright controls
(Chrome shows "controlled by automated test software"), not in another browser. Do the work that
needs no browser while you wait.

If a session is open and the secrets option is off, do not log it out. Read the user in the account
menu and use that account. If it has no data for a case (for example no group of its own), create
the data through the API with a 15 s limit, and delete it at the end.

## Check

1. Desktop 1440x900, mobile web 390x844 (`browser_resize`).
2. Do the steps of each picked case, from the start page to the result.
3. Obey the "Browser notes" of `project.md`.
4. Look at a screenshot before you trust a text check. In another language, an "is absent" check
   passes and proves nothing.
5. You can mock one endpoint with `page.route` to reach a state. Then the result is Not proven, and
   the report names the mock. Never mock code that the diff changed.
6. Read the console: no new errors or warnings from the changed code.
7. Give every `fetch` in `browser_evaluate` an AbortController with a 15 s limit. A request that
   never ends blocks the MCP for the whole session.
8. If the MCP hangs, end only the Chrome whose parent is the `playwright-mcp` process of this
   session. Then log in again.
9. `browser_wait_for` reads only the top page. For text inside an iframe, use
   `browser_run_code_unsafe` with a frame locator.

## Record (`--video`, `--returned`, `/prs --test`)

1. Check that the Playwright tool `browser_start_video` exists ("Tools that load late" in
   `agents.md`). If it is missing, the Playwright MCP started without `--caps=devtools`: tell the
   user to restart it ("Browser video" in `agents.md`), and continue without video.
2. Start: `browser_start_video` with `filename: ".playwright-mcp/<run>/{{TICKET_PREFIX}}-<n>.webm"`
   and the viewport as `size`. Then `browser_video_show_actions`.
3. For each case: `browser_video_chapter` with the C-number as `title` and
   `<case> → <expected result>` as `description`. Stay on the result for 2 seconds.
4. `browser_stop_video`. Move the file to
   `{{RECORDINGS_DIR}}/<branch without {{BRANCH_PREFIX}}/>/{{TICKET_PREFIX}}-<n>-<commit, 7 characters>.webm`.
   A second tab gives `…-2.webm`. Delete the video of an older commit of the same ticket and branch
   only if this run made it. With two tabs open, a recording gives one file per tab (`<name>.webm`,
   `<name>-1.webm`). Find the file of the active tab by a frame and delete the other one.
5. Never show a login form with a typed password in a video: log in before the recording.

## Stop

Kill your runner PID and the listeners on your own pair, because a dev server can outlive the
runner. Run `wf release <run> --ports`. Delete `.playwright-mcp/<run>/`, and `.playwright-mcp/` if
it did not exist before the run. Delete the data that you created on the server, and nothing else.
