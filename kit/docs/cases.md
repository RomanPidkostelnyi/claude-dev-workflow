# Test cases

The specs repository holds the test cases in YAML files. `wf sync` prints the specs commit. Pass it
as `--commit`. If `wf sync` prints no specs line, there is no specs repository: use the ticket and
the spec text as the list, and skip "Find".

## Find

1. C-numbers in the ticket or its latest failed QA comment: `cases ids "C1 C2" --commit <c>`.
2. The spec link in the ticket: `cases page "<link>" --commit <c>`.
3. No link: `cases search "<feature words>" --commit <c>`, then `cases page` on the best file. Read
   the spec page next to it to be sure that it is the same feature.

`cases` hides cases that are only for iOS or Android. A case with no platform counts for web. If
nothing fits, use the ticket and spec text as the list, and say so. Never invent a C-number.

## Pick, before the code

| Group | Rule |
| --- | --- |
| Basic flow | The main path of the screen. At most 5 for each page |
| Touched | Other cases that this change can affect. At most 5 for each ticket |
| Left out | Everything else. Give the count |

A case that failed in QA is always picked and does not count in the limits. Write the list in the
run file: C-number, text, group, and how to check it. The plan of a big feature shows it.

While you build, mark each case: in code, unit test, needs backend, missing.

## Check, before the PR

Check basic flow first. If the change is visible, check in the browser (`browser.md`). If not,
check through the code and the unit tests.

| Result | Meaning |
| --- | --- |
| Pass | Seen with real data, or proven by a test when nothing is visible |
| Fail | The expected result did not show |
| Not proven | It worked only with fake data or a mock |
| Not checked | It could not be reached. Give the reason |

Never write Pass for a check with fake data.

## When a case fails

Run the same case on `{{BASE_BRANCH}}`:
`git worktree add --detach <scratchpad>/base origin/{{BASE_BRANCH}}`, start it on another port pair,
and remove it after.

| Why | Action |
| --- | --- |
| It also fails on `{{BASE_BRANCH}}`, and the ticket does not ask for it | Report it. Open the PR |
| This change broke it, or the ticket asks for it | Fix it, then check again |
| It needs the backend | Open the PR with `Part of` and a gap row |
| Not fixable for another reason | No PR. See "Give up" in `ship.md` |

## In the PR

One table under `## Details`: C-number, text, result, how it was checked, video. A basic flow case
that is Not proven or Not checked is also named above the rule.
