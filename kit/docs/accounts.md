# Test accounts

The accounts are in the file of `ACCOUNTS_FILE` in `~/.claude-dev-workflow/config.env`, as
`<ACCOUNT>_USER=…` and `<ACCOUNT>_PASS=…` lines. Only the user writes this file. Never open, print,
grep or copy it. Never type a password from a chat message. Never ask the user to log in: you log
in yourself.

The "Test accounts" section of `project.md` says which account to use for which case, and on which
server the accounts exist. Without a reason to use another account, use `DEFAULT_ACCOUNT` of
`config.env`.

## Log in

If `LOGIN_URL` in `config.env` is not empty:

1. Run `~/.claude-dev-workflow/bin/wf login http://localhost:<host port> --account <account>`.
   Without `--account`, it uses `DEFAULT_ACCOUNT`. If the cached token of the account is valid,
   `wf login` uses it. If not, it logs in one time through the API. It prints the path of a
   snippet, for example `.playwright-mcp/login-user1.js`.
2. Call `browser_run_code_unsafe` with that path as `filename`. The snippet sets the token cookie
   for the page and opens the start page. The snippet holds no secret.
3. Look at a snapshot. The page must show a user and no sign-in button.
4. Delete the snippet file.

If `LOGIN_URL` is empty, log in through the login form of the app. Put the **name** into each field
with `browser_type`: `text: "<ACCOUNT>_USER"`, then `text: "<ACCOUNT>_PASS"`. Playwright replaces
the name with the value and hides the value in its output. This works only when the Playwright MCP
started with `--secrets <the file of ACCOUNTS_FILE>`. Read its flags with
`ps -o command= -p <playwright-mcp pid>`. If `--secrets` is missing, or a field shows the name
itself, the cases that need a login are Not checked.

Log in before the first case and before a recording.

If the login fails, do not try again and do not try another account. The cases that need a login
are Not checked, with the error of the login. Do not ask the user.

If a page shows the sign-in page again after the login, the session ended. Log in again one time.

## Rules

- On a server that does not have the accounts, the cases that need a login are Not checked.
- Never log out in the browser. `wf login` gives all sessions of this machine one token for each
  account, thus a log out ends the session for each of them.
- Do not change the password, the email or the settings of an account. If a case must change a
  setting, set it back at the end.
- To change the user, log in with the other account. The new cookie replaces the old cookie.
- A Playwright script can read the token from `~/.claude-dev-workflow/state/token-<account>` after
  `wf login`. Never print the token.
- Use two browser contexts only when a case needs two users at the same time.
