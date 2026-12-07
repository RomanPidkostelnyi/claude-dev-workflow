# Agent tools

The skills run in Claude Code, Codex and Antigravity. The skill files use the general words of this
file. This file says what each word means in each tool. If your tool is not in a table, use the
"Other" row.

The skill files write commands in the slash form (`/work`, `/prs --test`). In Codex, the same skill
starts with `$work`.

## Fresh agent

A subagent that starts with an empty context and gets only the prompt that the skill gives. A
reviewer is always a fresh agent, never a fork or a clone of the session, so that it never sees the
reasons of the author. Give each agent the short name that the skill says, and write down its ID or
name in the run file.

| Tool | How |
| --- | --- |
| Claude Code | The `Agent` tool with `subagent_type: "general-purpose"`. Use the `description` for the name. |
| Codex | Ask for a subagent with the prompt. Say that it must not get the history of this thread. `/subagents` shows the running agents. |
| Antigravity | `invoke_subagent` with a custom subagent that has the write tools (`define_subagent`, or a file in `~/.gemini/config/agents/`). Do not use `self`, because it is a clone of the session. |
| Other | See "No subagents". |

## Own worktree

An agent that changes code works in its own git worktree, so that parallel agents never mix their
changes. An agent "in this folder" works in the folder of the session and changes nothing.

| Tool | How |
| --- | --- |
| Claude Code | `isolation: "worktree"` on the `Agent` call. The agent starts in the new worktree. |
| Antigravity | The workspace option `branch` of `invoke_subagent`. |
| Codex and other | Make the worktree first: `git worktree add --detach <scratchpad>/wt-<unit> origin/<base branch>`. Put the path in the prompt. The agent runs `cd <path>` first and runs every command there. |

When the skill removes an agent worktree, remove only the worktrees of this run. If git says that a
worktree is locked, do not force it. Also delete the empty temporary branches of the agent worktrees
of this run (Claude Code names them `worktree-agent-<id>`) after a check that they have no commits
of their own.

## Reading agent

A fresh agent for reading, sorting, searching and triage. Give it a cheaper, faster model when the
tool allows it. Fixers, reviewers and verifiers use the model of the session.

| Tool | How |
| --- | --- |
| Claude Code | `model: "sonnet"`. For a wide code search, `subagent_type: "Explore"`. |
| Codex | Name the cheaper model in the request, or set `agents.default_subagent_model` in `~/.codex/config.toml`. |
| Antigravity | A custom subagent with `model: flash`, or the built-in `research` subagent for a read-only search. |

## Message an agent

Send a follow-up to an agent that ran before, so that it keeps its context and its worktree.

| Tool | How |
| --- | --- |
| Claude Code | `SendMessage` with the agent ID. |
| Codex | Send the follow-up to the agent thread. `/subagents` lists the threads. |
| Antigravity | Send a message to the subagent. |
| Other | Start a fresh agent with the last report of the old agent, its worktree path and the new message. |

## No subagents

If your tool cannot start subagents, or if they are turned off:

- Do the work of each agent yourself, one after the other. Ignore `--parallel`.
- For a reviewer, start a separate session from the shell, so that it starts with an empty context:
  `claude -p "<prompt>"` or `codex exec "<prompt>"`. Read its answer from the output.
- If you cannot start a separate session, do the review steps yourself, and write in the report and
  in the PR that the review was not independent.

## Background wait

`watch-prs wait` and the local app runner run for a long time.

| Tool | How |
| --- | --- |
| Claude Code | Run the command with `run_in_background: true`. The session wakes up when it ends. Wait for ports with the `Monitor` tool and an until-loop. |
| Other | Run `watch-prs wait` in the foreground: it uses no tokens while it waits. Start the app runner with `nohup … &`, and wait for its ports with a shell loop: `for i in $(seq 60); do lsof -nP -iTCP:<port> -sTCP:LISTEN >/dev/null && break; sleep 5; done`. |

## Quick review

A review by the built-in review command of the tool, at a level: low for small work, high for a big
feature. The command must only report. Never let it change the code or post comments on GitHub.

| Tool | How |
| --- | --- |
| Claude Code | The `code-review` skill with the level as its argument (`low` or `high`). Run `git add -N <new files>` first, so that the new files are in the diff. |
| Codex | `/review` on the uncommitted changes. Ask for a strict review for the high level. |
| Other | The reviewer agent of `review.md`. |

## Questions to the user

Ask in your reply, as plain text. Do not use a multiple-choice question tool (such as
`AskUserQuestion` in Claude Code) when a skill says so, because such a tool shows at most four
options.

## Tools that load late

Claude Code loads some MCP tools only on request. Before the first browser video, find
`mcp__playwright__browser_start_video` with `ToolSearch`. Codex and Antigravity show all MCP tools at
the start, as `browser_start_video`.

## Browser video

The Playwright MCP server records video only when it starts with `--caps=devtools`. Check the
arguments:

| Tool | Check |
| --- | --- |
| Claude Code | `claude mcp get playwright` |
| Codex | `codex mcp list`, or `[mcp_servers.playwright]` in `~/.codex/config.toml` |
| Antigravity | `~/.gemini/config/mcp_config.json` |

After a change of the MCP config, the user must restart the tool or start a new session.

## Figma

Get the design context and a screenshot of each linked node through the Figma MCP server. In Claude
Code with the Figma plugin, load the `figma:figma-design-to-code` skill first.

## Scratch folder

`<scratchpad>` is the temporary folder of your tool for this session. If your tool has none, run
`mktemp -d` once at the start of the run and use that folder.

## Personal rules and memory notes

| Tool | Personal rules | Memory notes (`MEMORY_DIR` in `config.env`) |
| --- | --- | --- |
| Claude Code | `~/.claude/CLAUDE.md` and `~/.claude/rules/` | `~/.claude/projects/<folder of the repository>/memory/` |
| Codex | `~/.codex/AGENTS.md` | None. Leave `MEMORY_DIR` empty. |
| Antigravity | `~/.gemini/GEMINI.md` | None. Leave `MEMORY_DIR` empty. |

Never write a file into the config folder of a tool (`.claude/`, `.codex/`, `.agents/`, `.gemini/`)
of the repository, unless a skill says so.

## Attribution and refused calls

- End commits and PR bodies with the attribution lines that your tool or your instructions give. If
  there are none, add nothing.
- If your tool refuses a call (a permission prompt that the user declines, or a blocked command),
  do not try another way to do the same thing. Report it.

## Sandbox and permissions

The skills run `git fetch`, `gh` and the tools in `~/.claude-dev-workflow/bin/`. These need the
network and write outside the folder of the session: in `~/.claude-dev-workflow/`, in the specs and
backend clones, in the `.git` folder of the main checkout (a worktree keeps its commits there), in
the scratch folder and in `RECORDINGS_DIR`.

| Tool | What to allow |
| --- | --- |
| Claude Code | Allow the commands when it asks, or add them to the allowed commands of `settings.json`. |
| Codex | In `~/.codex/config.toml`, set `sandbox_workspace_write.network_access = true`, and add the folders above to `sandbox_workspace_write.writable_roots`. Or run with `sandbox_mode = "danger-full-access"`. |
| Antigravity | Allow terminal commands for the workspace, or approve them when it asks. |

## Sessions and `wf`

`wf take` links each claim to the process of the session, so that a claim of a session that ended
can be freed. `wf` looks for a parent process named `claude`, `codex`, `antigravity`, `agy` or
`gemini`. If it finds none, it uses the outermost process of the terminal, so the claim stays until
that terminal closes. To choose the process yourself, set `WF_SESSION_PID`.
