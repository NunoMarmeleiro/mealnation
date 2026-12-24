# Progress

Read this first in every session. Update it when you finish a task: tick the milestone item, add one line to the done log, and set the next step.

## Current focus

**M1: Auth + recipes + weekly meal-prep calendar**: start with [F01](features/F01-onboarding-diet-profile.md) (auth, profile, household trigger, foods seed), then manual recipes ([F04](features/F04-recipes.md)) and the week calendar with planned meals ([F05](features/F05-weekly-meal-prep-calendar.md)). The meal-prep calendar is the core; stock comes in M4 ([ADR-0015](adr/0015-meal-prep-core-batches.md)).

Next concrete step: #6 (common foods catalogue) and #7 (diet profile onboarding); each adds its own tables to the schema files with pgTAP tests. By hand: run `scripts/local_backend.sh` (function output is also in `.logs/api.log`), type a code from Mailpit (http://127.0.0.1:54324) into the simulator once to confirm the UI path, then tick the OTP criterion in F01 and the M1 sign-in item; while signed in, check that Settings shows the profile name and the household role from `/api/me`.

## Milestones

- [x] **M0 Foundations**: docs, ADRs, walking skeleton, CI
- [ ] **M1** Auth + recipes + weekly meal-prep calendar (F01, F04 manual, F05)
  - [x] First migration + RLS + SQL tests (profiles, households, members; later tables arrive with their issues)
  - [ ] `supabase-swift` client, email OTP sign-in (done in #4 except the hand check: typing a code into the simulator)
  - [x] `APIClient` target with `swift-openapi-generator` on `contracts/openapi.json`
  - [x] Auth middleware on the `api` function (Hono bridge from `@supabase/server`)
  - [ ] Seed of common foods
  - [ ] Manual recipe create/edit (`save_recipe` RPC)
  - [ ] Week view: planned meals by day and slot, create/move/delete, mark eaten, copy week
- [ ] **M2** Prep sessions and batches: cook events on the calendar, portions assigned to meals, fridge/freezer and eat-by (F06)
- [ ] **M3** Recipe import via URL and share extension (F04)
- [ ] **M4** Stock manager with movement ledger + barcode scan and Open Food Facts (F02, F03 part)
- [ ] **M5** "What can I make?", week coverage + cook & deduct with adjustments (F11, F07)
- [ ] **M6** Shopping list from the plan minus stock (F08)
- [ ] **M7** AI photo and receipt stock capture (F03)
- [ ] **M8** Nutrition targets + dashboard (F09)
- [ ] **M9** AI plan generation, recipe generation, prep timeline (F04, F05, F06)
- [ ] **M10** Households and sharing (F10)
- [ ] **M11** Android client (Kotlin + Compose)

## Known gaps and risks

- In a linked worktree, `scripts/check.sh db` runs on a Supabase stack of its own (`wt<n>-mealnation`, ports from 20000 + 100n) and removes it afterwards; each worktree checked at the same time adds a full set of containers. A run stopped with Ctrl-C or SIGTERM first waits for the running `supabase` command, then removes its stack; one killed with `kill -9` leaves its containers until the next `db` check in any worktree removes them. `supabase` commands typed by hand in a worktree still reach the main checkout's stack.
- The end-to-end sign-in test (`SupabaseBackendTests`) runs only with `SUPABASE_INTEGRATION=1 swift test` against a running local stack; `scripts/check.sh` and CI skip it. The hosted project needs `enable_confirmations` on and the code email templates set in the dashboard.
- With only Command Line Tools selected, `swift test` fails on a cold build (`TestingMacros` plugin not found) and passes on a warm one. `scripts/check.sh ios` therefore requires Xcode selected with `xcode-select`.
- The test-file `ask` rules cover Claude's file tools only; a Bash command that writes a test file isn't caught, and `bypassPermissions` mode skips the prompt.
- Gemini free-tier limits and model names change; check https://ai.google.dev/gemini-api/docs/models when an AI call fails with 404 or 429.
- `check_household_has_owner` raises English text instead of a stable code; [ADR-0017](adr/0017-business-rules-in-postgres.md) wants codes.
- "Membership", now on the glossary's _Avoid_ list, is still in [user-lifecycle.md](domain/user-lifecycle.md), SQL comments and test descriptions (`supabase/schemas/households/policies.sql`, `supabase/tests/`), and the policy name "members read their households' memberships", which needs a migration to rename. `scripts/check_glossary.ts` doesn't read any of these.
- Some feature specs still use words the glossary avoids ("servings", "swap"); fix each when it is next touched.
- Open questions with no issue yet: who saves foods and products looked up from USDA or Open Food Facts (F03, F04); who deletes capture photos after confirmation (F03); how recipe import converts units now that conversion is a Postgres rule (F04).

## Done log

One line each: what changed and where its details are.

- 2026-12-24: #49 `RequestFailure` moved to `Common`, reads the errors of all three clients (a 503 from PostgREST no longer looks like a general failure) and builds the shared sentences ([ADR-0018](adr/0018-ios-feature-modules.md)).
- 2026-12-24: #48 each iOS feature owns its domain types in a `Domain/` folder beside `UI/`; the shared `Domain` module is gone ([ADR-0020](adr/0020-boundaries-own-their-domain.md)).
- 2026-12-23: #45 `SessionStore` follows the session while the app runs: when the server ends it, sign-in replaces the tabs and says so, and `ProfileError.signedOut` is gone ([ADR-0018](adr/0018-ios-feature-modules.md)).
- 2026-12-23: #44 tables in `public` grant nothing by default, and `anon` has no access, so a read without a user token fails instead of looking empty ([ADR-0017](adr/0017-business-rules-in-postgres.md)).
- 2026-12-22: #41 `scripts/check_feature_errors.pl` (`ios` area) makes every protocol in a feature module throw that feature's error; the sign-in client now throws `SessionError` ([ADR-0018](adr/0018-ios-feature-modules.md)).
- 2026-12-22: #42 `scripts/check_glossary.ts` fails on identifiers that use a glossary _Avoid_ word (it renamed the AI task `meal-plan` to `week-plan`); a rule for copied code, met by the Hono bridge.
- 2026-12-22: #40 `route_contract_test.ts` makes every `api` route that is not public answer 401 without a token and declare its 401 and 500 (`route_violations.ts`).
- 2026-12-22: #39 Settings and sign-in say when the server can't be reached, apart from being offline (`RequestFailure` in `SupabaseBackend`).
- 2026-12-22: #37 the `db` check area uses its own Supabase stack in a linked worktree (`scripts/worktree_stack.sh`, Known gaps above).
- 2026-12-22: #38 `scripts/local_backend.sh` starts the stack and serves `api`, with function output in `.logs/api.log`.
- 2026-12-21: #5 authenticated `api` path: auth middleware and `GET /api/me`, the generated `APIClient` target with a bearer-token middleware, and the Settings tab showing the profile and household role ([ADR-0018](adr/0018-ios-feature-modules.md)).
- 2026-12-18: Retro on #27: the Stop hook blocks when git fails, the Supabase CLI is pinned in `ci.yml`, this log is one line per entry.
- 2026-12-18: #27 architecture: business rules in Postgres ([ADR-0017](adr/0017-business-rules-in-postgres.md)), iOS feature modules ([ADR-0018](adr/0018-ios-feature-modules.md)), schema files ([ADR-0019](adr/0019-schema-files.md)). PRs #28 to #32.
- 2026-12-16: #4 sign-in with an email code and a household of one, except the hand check above. PRs #21 to #23.
- 2026-12-15: Grilled #4: one owner per household, soft delete with a grace period ([ADR-0016](adr/0016-soft-delete-with-grace-period.md)), user states ([user-lifecycle.md](domain/user-lifecycle.md)), recipes have an author. PR #19.
- 2026-12-13: "Docs: read before" map in AGENTS.md; `ready-for-agent` issues are the tickets; M1 split into #4 to #14.
- 2026-12-13: Domain glossary ([GLOSSARY.md](../GLOSSARY.md)).
- 2026-12-13: The weekly meal-prep calendar became the core, stock the second pillar ([ADR-0015](adr/0015-meal-prep-core-batches.md)).
- 2026-12-12: M0 foundations: ADR-0001 to ADR-0014, walking skeleton, CI, and `scripts/check.sh` with its hooks.
