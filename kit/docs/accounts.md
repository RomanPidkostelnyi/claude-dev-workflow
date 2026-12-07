# Test accounts

The logins are in `~/.claude-dev-workflow/accounts.env`. Only the user writes this file. Never open,
print, grep or copy it. Never type a password from a chat message.

To know which accounts exist, print only the names:

```bash
cut -d= -f1 ~/.claude-dev-workflow/accounts.env
```

Names: `<FOLDER>_<ROLE>_LOGIN` and `<FOLDER>_<ROLE>_PASSWORD`. Folder is the worktree folder in
capitals with `_` (`MY_WORKTREE`). Roles: `OWNER`, `MEMBER`, `SECOND`. Use only the accounts of your
own folder.

Log in through the browser: put the **name** into the field with `browser_type`
(`text: "MY_WORKTREE_OWNER_PASSWORD"`). Playwright replaces the name with the value and hides the
value in its output. This works only when the Playwright MCP started with `--secrets`. If the field
shows the name itself, stop, and report that the secrets option is off.

One try for each account. If a login fails, do not try it again and do not try other accounts. If
the server limits the sessions of an account, log in once for each run. Use two browser contexts
only when a case needs two users at the same time.
