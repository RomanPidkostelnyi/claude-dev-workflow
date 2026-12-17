# Project rules

The skills read this file for everything that is special to your repository. Copy it to
`project.md`, replace the examples with the facts of your repository, and run `./install.sh`.
Keep each section heading: the skills find the sections by these names. Write "None." under a
heading that does not apply.

## Setup

The commands that make a fresh worktree ready. The skills run them in each new worktree and after
a merge of the base branch.

```bash
pnpm install --frozen-lockfile --prefer-offline
pnpm run codegen
```

## Verify commands

Run for each package that a change touches. `<package>` is the package name, `<files>` the changed
files.

```bash
{ git diff --name-only --diff-filter=d HEAD; git ls-files --others --exclude-standard; } | xargs -r pnpm exec prettier --write --ignore-unknown
pnpm --filter <package> exec eslint <files>
pnpm --filter <package> exec tsc --noEmit
pnpm --filter <package> test --coverage=false
```

## Verify notes

- Pass Jest flags directly: `test -- --flag` runs zero tests and exits 0.
- If you changed `locales/en.json`, run `pnpm run i18n:extract --dry-run`.

## CI checks

The checks of the CI build. The `/prs` fixer runs them locally after a merge of the base branch,
because it cannot read the CI logs.

```bash
pnpm --filter <package> exec eslint . --ext ts,tsx
pnpm --filter <package> exec tsc --noEmit
pnpm --filter <package> test --coverage=false
```

## Never stage

- `apps/shell/index.html` (the local runner writes it)

## Code rules

The rules that a reviewer checks in every diff, in addition to the instruction files of the
repository.

- No task ID in code, test names or strings.
- Links use the router link component, never a raw `<a>`.
- Text fields use the shared form field component.
- `await` each promise that can reject inside `try/catch`, or attach `.catch(...)`.

## Docs to read

- Test quality guide: `docs/UNIT_TEST_QUALITY.md`
- List and feed work: `docs/VIRTUALIZED_LISTS.md`

## Risky areas

A ticket in one of these areas is never small, and a fix that must change one of them is too big
for `/work --simple` and for a PR fixer.

- The data sync between the shell app and the embedded apps
- Virtualized lists
- Navigation guards

## Hand-off rules

Tickets that belong to another skill. `/work` and `/triage` list them under "For /<skill>".

- Tickets about the data sync of `packages/data-sync` → `/sync-ticket`

## Local apps

- App names: `admin`, `chats`, `feed`, `settings`
- Servers: `test`, `staging`. The default is in `DEFAULT_SERVER` of `config.env`.
- Start command, with the server, the apps and a port pair from `wf ports`:

  ```bash
  env DEV_SERVER=<server> DEV_APPS="<apps>" HOST_PORT=<host port> APPS_PORT=<apps port> pnpm run local-apps
  ```

## Browser notes

- Find an embedded app frame by its route (`localhost:<apps port>/chats/…`), not by its file path.
  A hidden prefetch frame can exist.

## Test accounts

- Only the `test` server has the accounts of `ACCOUNTS_FILE`. On another server, the cases that need
  a login are Not checked.
- Accounts:

  | Account | Use it for |
  | --- | --- |
  | `USER1` | The default user (`DEFAULT_ACCOUNT`). |
  | `USER2` | A second user, when a case needs two users. |
  | `ADMIN` | A page of the `admin` app. |

- An account keeps at most 8 sessions. Each login over the limit ends the oldest session.

## E2e

- Test folder: the value of `E2E_TESTS_DIR` in `config.env`.
- Test writer guide: `.agents/skills/e2e-test-writer/SKILL.md`. Read it in full and follow it.
- Conventions: import `test` and `expect` from `tests/utils/testBase.ts`. Log in through the
  worker fixture. Create the data of a test through the API helpers in `beforeEach`, and delete it
  in `afterEach`. Create generated accounts once in `beforeAll`.
- Do not edit: `playwright.config.ts`, `e2e/package.json`, `e2e/tsconfig.json`.
- Server URL: `https://test.example.com`
- Run one spec file:

  ```bash
  cd e2e && BASE_URL=https://test.example.com ~/.claude-dev-workflow/bin/wf slot e2e -- pnpm exec playwright test <spec file> --project=chromium --reporter=line
  ```

- Type check: `pnpm --filter e2e exec tsc -p .`
- Server check, before the first run. The first command must print the build values, and the two
  smoke tests must pass:

  ```bash
  curl -s https://test.example.com/ | grep -oE '"(webBuild|backendBuild)" : "[^"]*"'
  BASE_URL=https://test.example.com ~/.claude-dev-workflow/bin/wf slot e2e -- pnpm exec playwright test tests/specs/login.spec.ts --grep "C680" --max-failures=1 --reporter=line
  ```

- PR reviewer (GitHub login): `qa-lead`
- Verifier of a follow-up ticket (tracker login): `qa.lead`
- Accounts: `e2e/.env` of the main checkout. Copy it into a worktree that does not have it. Never
  print it.

## Backend map

Where the backend clone keeps each kind of fact. `/gaps` and the reviewers use it.

- Overview docs: `AGENTS.md`, `docs/REST_API.md`, `docs/<FEATURE>.md`
- Endpoints: `src/main/kotlin/**/rest/*Resource.kt` (path, method, permission annotations)
- Request and response types: follow the types of the endpoint method
- Errors: `Errors.kt`
- Permissions: the permission annotation of the endpoint
- Live events: `docs/WS_STREAMING.md`, `docs/NOTIFICATIONS.md`
- User settings: `src/main/kotlin/**/settings/keys/`

## Published API schema

- URL of the published schema: `https://example.com/openapi/develop-openapi.yaml`
- Build against an unmerged backend PR: add the commit trailer `Openapi-Schema-PR: <n>`.

## Backend changes

`/prs` uses this section for the PRs of the backend repository, and `/work --blocked` for a small
backend change. Both need `backend` in `OTHER_PR_REPOS` of `config.env`. Write "None." if the skills
must not change the backend.

- Backend ticket: the summary starts with `[backend]`.
- Base branch: `develop`
- Read first: `AGENTS.md`, `docs/REST_API.md` and the docs of the area.
- Tool check: `java -version` gives version 21. If not, stop and ask the user to install it.
- Checks: run each command in `wf slot heavy -- …`.

  ```bash
  ./gradlew spotlessApply
  ./gradlew clean build -x test
  ```

- Tests: `./gradlew test --tests '<test classes>'`. They need Docker. If Docker is missing, CI runs
  them. Say so in the report.
- A failed CI check: read the log at the link of the check.
- Merge commit: `git merge --no-ff -m "Merge develop into <branch>" origin/develop`
- Fix commit: `<type>(<scope>): <what changes> (ABC-<n>)`, as the commits of the PR.
- PR body: as "Pull request messages" in `AGENTS.md` says. Name each API change.
- Small change (`/work --blocked`): about 5 non-test files or fewer, with a pattern that the backend
  has already (a field on a response type, a query parameter, an enum value, an access check), and
  no database migration.
- Too big (for a PR fixer): more than about 5 non-test files, a database migration, or an API change
  that the PR does not make already.
- Reviewer: no business logic in a resource, the tests, and each API change in the PR body.
- CI check: `Build`, at most 60 minutes.
- App on a backend PR: the schema of PR `<pr>` is at `https://example.com/openapi/pull/<pr>.yaml`,
  and `curl -fsSI <url>` must give 200. Build the API client on it with
  `OPENAPI_SCHEMA_URL=<url> pnpm run codegen`. The commit has the trailer `Openapi-Schema-PR: <pr>`.
  The PR body says: "This PR needs my-org/backend#<pr>. Merge the backend PR first." To go back to
  the schema of the base branch, run `pnpm run codegen`.

## Specs changes

`/prs` uses this section for the PRs of the specs repository. It needs `specs` in `OTHER_PR_REPOS`
of `config.env`. Write "None." if the skills must not change the specs.

- Fix commit: `spec(<area>): <what changes> (ABC-<n>)`, as the commits of the PR. The body says why.
- The specs repository has no CI. The checks are the full diff and the `cases` tool.
