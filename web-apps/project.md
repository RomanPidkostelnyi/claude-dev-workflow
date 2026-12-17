# Project rules: web-apps

The facts of the Welley `web-apps` monorepo for the workflow skills. Copy this file to `project.md`
in the root of your clone of the workflow repository, then run `./install.sh`. See `SETUP.md` next
to this file.

## Setup

Run in each new worktree and after a merge of the base branch.

```bash
pnpm install --frozen-lockfile --prefer-offline
pnpm run build:api
```

## Verify commands

Run for each workspace that a change touches. `<workspace>` is the workspace name, `<files>` the
changed files.

```bash
{ git diff --name-only --diff-filter=d HEAD; git ls-files --others --exclude-standard; } | xargs -r pnpm exec prettier --write --ignore-unknown
pnpm --filter <workspace> exec welley-eslint <files> --ext ts,tsx
pnpm --filter <workspace> exec tsc --noEmit
pnpm --filter <workspace> test --coverage=false
```

## Verify notes

- Pass Jest flags directly. `test -- --flag` runs zero tests and exits 0.
- If `tsc` reports errors in files that you did not change, run `pnpm run build:api` once. The
  `components` workspace has old errors in test files. Your changed files must have none.
- If you changed `locales/en.json`, run `pnpm run i18n:extract --dry-run`.
- If you changed the English text of a key, or use a key in a new place, check the meaning. A new
  meaning needs a new key (`packages/i18n/AGENTS.md` § Keys).
- `pnpm exec` rewrites `pnpm-lock.yaml`. Run `git checkout -- pnpm-lock.yaml`, unless you changed a
  dependency.
- If a local run fails with `EACCES` under `coverage/lcov-report/`, keep `--coverage=false`.

## CI checks

The checks of the TeamCity build. The CI logs are not available to the agents, so `/prs` runs these
locally after a merge of `develop`.

```bash
pnpm --filter <workspace> exec welley-eslint . --ext ts,tsx
pnpm --filter <workspace> exec tsc --noEmit
pnpm --filter <workspace> test --coverage=false
```

If the PR changes a file in a `locales` or `locales-meta` folder, also run
`pnpm --filter scripts i18n:validate --source`.

## Never stage

- `apps/host/index.html` (the local runner rewrites it)
- `pnpm-lock.yaml`, unless a dependency changed
- `e2e/.env` and every other `.env`

## Code rules

- No task ID (`WLSY-1234`) in code, test names, `describe` blocks, identifiers or strings.
- No comment, except `TODO`. This is a personal rule of the author of this setup. Remove this line if
  you follow the "Comments" rule of the root `AGENTS.md`.
- Every text input and textarea uses `CommonFormField`. A character limit is its `maxChars`.
- Links use `AppsLink` from `@welley/router`, never a raw `<a>`. Use `getRoute` and typed routes.
- Avatars and covers of users, groups and channels use `getUserImage` or `getUserImagePreview` with
  the `imgSize` of the slot. Always pass the `blurHash`.
- In a workspace with `i18n.ts`, write user text through `t()` or `<Trans>` and add the English text
  to `locales/en.json`.
- `await` each `.unwrap()` in `try/catch`, or attach `.catch(...)`.
- Do not edit `useInfiniteScrollVirtualizer`. Put a `TODO` at the call site instead.
- Do not change the behaviour of the shared editor. Add an opt-in prop.
- Do not import RTK hooks from `@welley/openapi`. Use the `api.ts` of the owning package.
- Lazy-load new modals and mobile branches with `lazyWithRecovery` and `Suspense`.
- A new test file uses the folder rule: `Foo.tsx` moves to `Foo/index.tsx`, and the test is
  `Foo/index.test.tsx`.
- Build test data in the shape of the real API answer. Check the field in
  `packages/openapi/dist/api.ts`. Use the factories of `packages/testing/helpers`.
- Usernames and channel names are stored without `@`. The UI shows `@` through
  `getDisplayUsername`.
- On mobile, each page renders its own header. The host has no header below `BREAKPOINTS.xs`.
- Code comments, commit messages, PR text and tracker text obey ASD-STE100, as the root `AGENTS.md`
  says. No contraction, no idiom, and no word that is not in the STE dictionary, such as "opt-in".
  Check each sentence before you post it: at most 20 words for an instruction and 25 for a
  description, the thing that does the action is the subject, and "thus" instead of "so".
- Keep the `<!-- bugsy:reviewer-guide -->` block of a PR body as it is.

## Docs to read

- Test quality: `agents_docs/UNIT_TEST_QUALITY.md`
- Feed, timeline, virtualized lists, post cards: `agents_docs/VIRTUALIZED_FEED_GUIDELINES.md`
- PR body: `agents_docs/PR_MESSAGES.md` when it exists, else "Pull request messages" in the root
  `AGENTS.md`
- Data bridge: `packages/openapi/dataBridge/AGENTS.md`
- An unmerged backend schema: `agents_docs/BACKEND_OPENAPI_SCHEMA.md`
- The pointer table of the root `AGENTS.md` names the `AGENTS.md` of each area.

## Risky areas

- The data bridge between the host and the iframe apps (`packages/openapi/dataBridge`,
  `requestData*`, the RTK cache sync between the host and an iframe)
- A change that must touch both the host and an iframe app
- Virtualization (`useInfiniteScrollVirtualizer`, virtualized feeds)
- Navigation guards

## Hand-off rules

- Data-bridge work → `/bridge-ticket`. Read and follow `.claude/skills/bridge-ticket/procedure.md` of
  web-apps: a failing contract scenario first, then the fix, then `pnpm run test:e2e:bridge`. It is
  data-bridge work when the ticket names `packages/openapi/dataBridge`, `requestData*` or
  `[data bridge]`, or when the cause is the host and iframe cache: a host invalidation, patch or
  refetch that an iframe query does not get (for example a local `injectEndpoints` override), or stale
  or duplicated data between the host and an iframe app.

## Local apps

- App names: the workspace names that `pnpm run local-apps` uses (`admin`, `chats`, `user-feed` …).
  All apps share the apps port.
- Servers: `lunar`, `meteor`, `dust`, `terra` and `test`. An unknown name silently becomes `lunar`.
- Start command, with a server, the apps and a port pair from `wf ports`. Use the env mode. Never pipe
  answers into the prompts.

  ```bash
  env LOCAL_APPS_SERVER=<server> LOCAL_APPS_APPS="<apps>" LOCAL_HOST_PORT=<host port> LOCAL_APPS_PORT=<apps port> pnpm run local-apps
  ```

- The runner kills each process that listens on its ports. Check that the pair is free right before
  the start.
- Never start a second runner in the same folder, because the runner rewrites `apps/host/index.html`.
  To see what a running runner serves, read `DEV_API_URL` and `MULTI_DEV_APPS` in `ps eww <pid>`.
- Never `pkill -f run-server-apps-locally.js`, and never run `/stop-all-apps`. They stop the runners
  of other worktrees.
- Vite can outlive the runner. Kill the listeners on your own pair when you stop.

## Browser notes

- Find an app iframe by its route (`localhost:<apps port>/chats/…`), not by `/apps/<app>/`. A hidden
  prefetch iframe can exist.
- The browser keeps one login for `localhost`, so use one server for a whole run.
- A text check in another language passes and proves nothing. Look at a screenshot.

## Test accounts

- Only the `test` server has the accounts of `e2e/.env`. On another server, the cases that need a
  login are Not checked.
- Accounts:

  | Account | Use it for |
  | --- | --- |
  | `USER4` | The default user. |
  | `USER5` | A second user, when a case needs two users. `USER3` is a third user. |
  | `MOD1` | A moderator case. `MOD2` is a second moderator. |
  | `ADMIN` | A page of the `admin` app. |
  | `USER1` | Only a case that needs its data, for example a group `e2e_forum_*`. |

- An account keeps 8 sessions. Each login over the limit ends the oldest session. The e2e suite
  logs in with `USER1`, `USER2` and `ADMIN` many times, thus a session of these accounts can end
  after some minutes while an e2e run goes on. The e2e suite does not use `USER4`, `USER5`, `MOD1`
  and `MOD2`.

## E2e

- Test folder: `e2e/tests/ui`. Specs in `tests/ui/specs/<area>/`, page objects in `tests/ui/pages/`
  (register a new one in `testBase.ts`), test data in `tests/ui/testData/`.
- Test writer guide: `.agents/skills/e2e-test-writer/SKILL.md`. Claude Code does not load skills
  from `.agents/`, so read the file in full and follow it. Also read `e2e/AGENTS.md`.
- Conventions:
  - Import `test` and `expect` from `tests/ui/utils/testBase.ts`.
  - Log in through `workerAuth`.
  - Create the data of a test through the API helpers in `tests/ui/utils/apiHelpers/` in
    `beforeEach`, and delete it in `afterEach`.
  - Create generated accounts once in `beforeAll` and delete them in `afterAll`. Follow
    `utils/reportFlow` or `specs/chats/createGroupConversation.spec.ts`.
  - Never call `POST /e2e/reset`.
  - The test title starts with the C-number, `"[C101443] …"`. The nightly run reads the ID and
    records the scenario on `/qa`.
- Do not edit: `playwright*.config.ts`, `playwright.lab.ts`, `run-ci.sh`, `e2e/package.json`,
  `e2e/tsconfig.json`, `.env.example`.
- Do not touch: `tests/bridge`, `tests/lab`, `tests/navigation`, `tests/feed-performance`,
  `tests/api`.
- Server URL: `https://test.allroads.social`. `BASE_URL` is empty in `e2e/.env`, so always pass it.
  A run without it targets localhost and can leave data on the server.
- Run one spec file:

  ```bash
  cd e2e && BASE_URL=https://test.allroads.social ~/.claude-dev-workflow/bin/wf slot e2e -- pnpm exec playwright test tests/ui/specs/<area>/<file>.spec.ts --project=ui-chromium --reporter=line
  ```

- Type check: `pnpm --filter welley-social-e2e exec tsc -p .`
- Server check. The first command reads the builds without a login. Run the smoke tests only when
  it prints them. C680 logs in and creates no data. C708 creates a group and shows that the iframes
  render, because a login can pass while every iframe is broken.

  ```bash
  curl -s https://test.allroads.social/ | grep -oE '"(toolbarBuild|platformBuild)" : "[^"]*"|"toolbarBuildDate" : [0-9]+|"baseUrl" : "https[^"]*"'
  cd e2e && BASE_URL=https://test.allroads.social ~/.claude-dev-workflow/bin/wf slot e2e -- ../node_modules/.bin/playwright test \
    tests/ui/specs/authentication/login.spec.ts tests/ui/specs/search/search.spec.ts \
    --project=ui-chromium --grep "C680|C708" --max-failures=1 --reporter=line --output=<scratchpad>/gate-results
  ```

  `toolbarBuildDate` is the build time in milliseconds. Code that merged after it is not on the
  server yet.
- PR reviewer (GitHub login): `seanmoore-qa`
- Verifier of a follow-up ticket (YouTrack login): `sean.moore`
- Accounts: `e2e/.env` of the main checkout. A worktree does not have it, because it is gitignored:
  copy it. Never print it. Each account keeps at most 8 sessions, and other people use the same
  accounts.
- Some YouTrack accounts cannot set the `qa-e2e-task` tag on a new ticket. Then the report says that
  the tag is not set.

## Backend map

The backend is `Welley-Social/platform` (Quarkus and Kotlin).

- Overview docs: `AGENTS.md`, `agents_docs/REST_API.md`, and the feature doc of the area in
  `agents_docs/` (`GROUP_*.md`, `EVENTS.md`, `NOTIFICATIONS.md`, `UPLOADS.md`, `RBAC_HOWTO.md`,
  `WS_STREAMING.md`). Also `specs/`: a "Later" or "Out of scope" line there is good evidence.
- Endpoints: `src/main/kotlin/wellesley/core/rest/*Resource.kt` (`@Path`, `@GET`, `@POST`,
  `@RestQuery`, `@RBACAuthorize`, `@PermitAll`)
- Request and response types: `src/main/kotlin/wellesley/core/models/`, from the types of the
  resource method
- Errors: the `Errors.kt` enums that the method uses
- Permissions: `@RBACAuthorize` on the method, and `agents_docs/RBAC_HOWTO.md`
- Live events: `agents_docs/WS_STREAMING.md`, `agents_docs/NOTIFICATIONS.md`
- User settings: `src/main/kotlin/wellesley/core/settings/keys/`
- The platform omits fields that are `null`. A `T | null` field arrives missing: read it with
  `?? null`, never `=== null`.

## Published API schema

- URL of the published schema: `https://s3.amazonaws.com/assets.animatron.com/openapi/develop-openapi.yaml`.
  An endpoint on platform `develop` reaches the generated client of web-apps only after it is in this
  file.
- Build against an unmerged platform PR: add the commit trailer `Openapi-Schema-PR: <n>`. See
  `agents_docs/BACKEND_OPENAPI_SCHEMA.md`.

## Backend changes

`/prs` uses this section for the PRs of `Welley-Social/platform`, and `/work --blocked` for a small
platform change. The platform is a Kotlin and Quarkus server.

- Backend ticket: the summary starts with `[platform]` or `[backend]`.
- Base branch: `develop`
- Read first: the platform `AGENTS.md`, `agents_docs/REST_API.md`, `agents_docs/WEB_APPS_IMPACT.md`
  and the docs of the area.
- Tool check: `/usr/libexec/java_home -v 21` must give a path. If not, stop and ask the user to run
  `brew install --cask temurin@21`.
- Checks: run each command in `wf slot heavy -- …`. If a command runs longer than the timeout of the
  shell tool, run it in the background.

  ```bash
  ./gradlew spotlessApply
  ./gradlew clean build -x test -x spotlessCheck
  ```

- Tests: they need Docker. On a machine without Docker, CI runs them. Say so in the report, and in
  the PR body: "The tests did not run on the local machine; CI runs them."
- A failed CI check: the TeamCity log is often not readable. Read the description of the check with
  `gh pr checks <n> -R Welley-Social/platform`. It can name the test classes that the `Test-Scope:`
  trailer misses.
- Merge commit: `git merge --no-ff -m "Merge develop into <branch>" origin/develop`. If you resolved
  a conflict, add `-m "Test-Scope: <tests of the resolved code>"`.
- Fix commit: `<type>(<scope>): <what changes> (WLSY-<n>)`, as the commits of the PR. No emoji. The
  last paragraph has the `Test-Scope:` trailer of the platform `AGENTS.md`, then the attribution
  lines.
- PR body: as "Pull request messages" in the platform `AGENTS.md` says. Name each API change and the
  web-apps ticket.
- Small change (`/work --blocked`): all of these are true.
  - About 5 non-test files of the platform or fewer.
  - The platform has the same pattern already, for example a field on a DTO, a query parameter, an
    enum value, an access check, a field of a WebSocket event, or an endpoint next to similar
    endpoints.
  - No database migration, no ActivityPub (federation) change, no new worker, and no cache or Redis
    change.
- Too big (for a PR fixer): more than about 5 non-test files, a database migration, an ActivityPub
  change, a new worker, a cache or Redis change, or a REST API change that the PR does not make
  already.
- Reviewer: the rules of the platform `AGENTS.md`. No business logic in a resource, the SQL rules,
  the tests, the `Test-Scope:` trailer, and each API change in the PR body.
- CI check: `Platform PR`, at most 90 minutes.
- App on a backend PR: `agents_docs/BACKEND_OPENAPI_SCHEMA.md` of web-apps gives the schema URL of
  platform PR `<pr>` (`…/openapi/branches/pull/<pr>-openapi.yaml`). `curl -fsSI <url>` must give 200.
  Build the API client on it with `OPENAPI_SCHEMA_FILE=<url> pnpm run build:api`. The commit has `Openapi-Schema-PR: <pr>` in its
  last paragraph, before the attribution lines (`agents_docs/BACKEND_OPENAPI_SCHEMA.md`). The PR
  body says: "This PR needs Welley-Social/platform#<pr>. Merge the platform PR first." To go back to
  the schema of `develop`, run `pnpm run build:api` without `OPENAPI_SCHEMA_FILE`.

## Specs changes

`/prs` uses this section for the PRs of `Welley-Social/specs`. The repository holds the spec pages
(Markdown) and the test cases (YAML). It has no `AGENTS.md` and no CI.

- Fix commit: `spec(<area>): <what changes> (WLSY-<n>)`, as the commits of the PR. The body says
  why, then the attribution lines.
