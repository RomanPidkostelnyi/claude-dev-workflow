# Queue

1. `wf sync`. `git status --porcelain` must be empty.
2. **Tickets.** Named: collect every `{{TICKET_PREFIX}}-\d+`, remove duplicates, keep the order. No
   key and no text: ask. {{STAGE_TODO}}: `search_issues` with
   `for: {{TRACKER_LOGIN}} {{STAGE_FIELD}}: {{{STAGE_TODO}}} #Unresolved sort by: created asc`,
   `customFieldsToReturn` `["Type", "{{STAGE_FIELD}}", "Priority", "{{FEATURE_FIELD}}"]`, all pages.
   The stage field is `{{STAGE_FIELD}}`. Do not use a field with a similar name. Remove duplicates
   and the excluded keys.
3. **Owned already.** `match-prs --local <all keys>` in one call.

   | Result | {{STAGE_TODO}} run | Named ticket |
   | --- | --- | --- |
   | Open PR of somebody else | Drop | Drop |
   | Open PR of the user | Drop | Own unit that continues in that PR (newest, name the others) |
   | `unfinished` is not `none` | Drop, report the branch and folder | Report and ask once |
   | `wf check` says taken | Drop, report the terminal | Drop, report the terminal |

4. **Other skills.** E2e tickets (summary starts with `E2E tests for`, or `{{E2E_TAG}}`) → "For
   /e2e". Tickets that match a "Hand-off rule" of `project.md` → the list of that skill. Backend
   tickets ("Backend ticket" in "Backend changes" of `project.md`) → drop: `--blocked` does them
   with their app ticket.
5. **Read.** `get_issue` for each ticket that stays (a reading agent for more than 8). Record the
   {{STAGE_FIELD}}. Drop resolved tickets. A ticket with an unresolved "depends on" is blocked: leave
   it out, do not change its {{STAGE_FIELD}}, list it under "{{STAGE_FIELD}} questions".
6. **Waiting for QA.** If the newest commit on `{{BASE_BRANCH}}` that names the ticket is newer than
   its latest QA failure, the fix is merged and QA did not check it yet. Drop and report it. See
   `returned-agent.md` step 2 for how to compare.
7. **Size.** Big = a new page or route, more than one app, more than about 8 non-test files, or an
   unclear spec. Type Epic, and mobile web page builds, are big. Big tickets go to "For /feature",
   except with `--all` or when named.
   With `--simple`, keep only small ones: Cosmetics or Minor, one-component UI bugs, known one-line
   patterns (a missing `type="button"`, a skip condition, a missing selector), small request fixes.
   Not small: Feature, whole screens, anything in a "Risky area" of `project.md`.
8. **Batches.** Tickets with the same screen, component, hook or root cause go in one unit, 2 to 5
   tickets. A ticket that continues in a PR is never batched. Lead = the largest ticket; it names
   the branch. Order: batches first, then single tickets. Named tickets keep the order of the user.
9. Print the arguments, one line per unit, one line per dropped ticket with the reason. Start.
