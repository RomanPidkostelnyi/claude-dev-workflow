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
