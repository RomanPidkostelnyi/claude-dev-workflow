# One unit

1. **Claim.** `wf take <run> --tickets "<all keys>" --branch <free_branch of the lead>`. Exit code 3:
   skip, report. Run `match-prs` for the keys again: a PR can be new.
2. **Branch.** `git checkout -b <free_branch> origin/{{BASE_BRANCH}}`, or "Continue in a PR of the
   user" in `ship.md`. Move each ticket to {{STAGE_IN_PROGRESS}} with `update_issue`
   `{"{{STAGE_FIELD}}": "{{STAGE_IN_PROGRESS}}"}`. This is the only {{STAGE_FIELD}} change, except a
   give-up.
3. **Understand.** Ticket, comments, attachments, links, spec, Figma, memory notes, the instruction
   file next to the code. Find the existing code first.
4. **Test cases.** "Find" and "Pick" in `cases.md`.
5. **Fix.** The smallest change. Scope guard:
   - Part needs the backend: build the frontend part, keep the waiting code with a `TODO` at each
     site, add a gap row.
   - All of it needs the backend, or a product or design decision that the ticket, spec and Figma
     do not answer: give up (`ship.md`) and report.
   - It turns out to match a "Hand-off rule" of `project.md`: stop the fix for that part. Do that part
     with the skill of the rule, in a unit of its own.
   - It turns out to be big (not named, no `--all`): give up, and list it under "For /feature".
   - `--simple`: give up above about 5 non-test files, or when a "Risky area" of `project.md` must
     change.
6. **Verify.** `verify.md`.
7. **Conflicts.** `ship.md`, first section.
8. **Review.** `review.md`.
9. **Check the cases.** `cases.md` and `browser.md`. If something changes, verify again. If the diff
   changed after the review by more than cosmetics, send it to the same reviewer once.
10. **Ship.** `ship.md`. Release the claim of the unit and its ports.
11. Start the next unit from `origin/{{BASE_BRANCH}}`. Carry nothing over.
