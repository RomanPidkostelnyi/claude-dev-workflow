# Verify

Run the "Verify commands" of `project.md` for each package that you changed. Run each install, type
check, unit test and build inside `wf slot heavy -- …`. Also obey the "Verify notes" of `project.md`.

- If the type check reports errors in files that you did not change, run the "Setup" commands of
  `project.md` once. Your changed files must have no errors.
- For each export that you changed, find each importer with
  `git grep -n "<name>" -- {{SOURCE_DIRS}}`. Read the call sites. Run the type check and the tests of
  the importers.
- If a suite fails and you think that your change is not the cause, save the diff with
  `git diff > "$(mktemp)"`, run `git checkout -- <changed files>`, run the suite, then
  `git apply <saved file>`. A failure without your change is a baseline failure: report it.
- If a shared component changed for one layout, the tests cover desktop and mobile web.
- Restore the lockfile with `git checkout -- <lockfile>`, unless you changed a dependency.
- `git status` shows only the files of the fix.

Then read the full diff. Each change has a ticket reason, nothing is outside the scope, and the
rules in `rules.md` hold. If you changed a repository instruction file, read the whole section
again. Each bullet must still hold only its own sentences.
