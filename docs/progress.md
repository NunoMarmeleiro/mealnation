# Progress

Read this first in every session. Update it when you finish a task: tick the milestone item, add one line to the done log, and set the next step.

## Current focus

**M1: Calendar** ([F05](features/F05-weekly-meal-prep-calendar.md)): meals as blocks on a calendar, with nothing but a name needed. Cooking covers meals; recipes, stock and the diet profile come later ([ADR-0021](adr/0021-meals-first-cooking-covers-them.md)).

Next concrete step: the #11 retro's issues, before any new feature: #60 (UI tests), #61 (a worktree's own local backend) and #62 (a flaky test). Then #53, cooking for a meal, with a fixed point ([F05](features/F05-weekly-meal-prep-calendar.md)).

By hand, left from sign-in: run `scripts/local_backend.sh` (function output is also in `.logs/api.log`), type a code from Mailpit (http://127.0.0.1:54324) into the simulator once to confirm the UI path, then tick the OTP criterion in F01 and the sign-in item below; while signed in, check that Settings shows the profile name and the household role from `/api/me`.

## Milestones

Each one is a [GitHub milestone](https://github.com/NunoMarmeleiro/mealnation/milestones). Only the current milestone has detailed issues; the next one is grilled first, then gets its own.

- [x] **M0 Foundations**: docs, ADRs, walking skeleton, CI
- [ ] **M1 Calendar** (F05)
  - [x] First migration + RLS + SQL tests (profiles, households, members)
  - [ ] `supabase-swift` client, email OTP sign-in (done in #4 except the hand check: typing a code into the simulator)
  - [x] `APIClient` target with `swift-openapi-generator` on `contracts/openapi.json`
  - [x] Auth middleware on the `api` function (Hono bridge from `@supabase/server`)
  - [x] Prototype that decides the calendar's layout (#52)
  - [x] Calendar with meals: add one by name, day and time (#11)
  - [ ] Cooking for a meal, with a fixed point (#53)
  - [ ] Several dishes, no cooking, people and meal type (#54)
  - [ ] Edit, move, delete and skip (#12)
  - [ ] Whole-week view and copy a week (#13)
  - [ ] Day view, view button, pinch and sideways (#56)
  - [ ] Current week readable offline (#14)
- [ ] **M2 Meal prep**: prep sessions that cover meals, and advance steps such as soaking (F06). Grill it before writing issues.
- [ ] **M3 Ready portions**: extras and leftovers in the fridge or freezer, eat-by dates (F06)
- [ ] **M4 Recipes**: foods catalogue, recipes by hand, a recipe behind a dish (F04; #6, #9)
- [ ] **M5 Recipe import**: from a link or the share menu (F04)
- [ ] **M6 Stock**: movement ledger, barcode scan and Open Food Facts (F02, F03 part)
- [ ] **M7 Plan with stock**: "What can I make?", coverage, cook & deduct (F11, F07)
- [ ] **M8 Shopping list** from the plan minus stock (F08)
- [ ] **M9 AI capture**: stock from photos and receipts (F03)
- [ ] **M10 Diet and nutrition**: diet profile, targets, dashboard (F01, F09; #7, #8, #10)
- [ ] **M11 AI planning**: week plans, recipes, prep timelines (F04, F05, F06)
- [ ] **M12 Sharing**: several people in one household (F10)
- [ ] **M13 Android** client (Kotlin + Compose)
- [ ] **Before release**: what must ship before the App Store, whatever the milestone (#18)

Later ideas, with no milestone: month and year views, undoing the last change, repeating meals, sync with Apple or Google Calendar, a "planned vs happened" report, the user's own tags.

## Known gaps and risks

- In a linked worktree, `scripts/check.sh db` runs on a Supabase stack of its own (`wt<n>-mealnation`, ports from 20000 + 100n) and removes it afterwards; each worktree checked at the same time adds a full set of containers. A run stopped with Ctrl-C or SIGTERM first waits for the running `supabase` command, then removes its stack; one killed with `kill -9` leaves its containers until the next `db` check in any worktree removes them. `supabase` commands typed by hand in a worktree still reach the main checkout's stack.
- The end-to-end sign-in test (`SupabaseBackendTests`) runs only with `SUPABASE_INTEGRATION=1 swift test` against a running local stack; `scripts/check.sh` and CI skip it. The hosted project needs `enable_confirmations` on and the code email templates set in the dashboard.
- With only Command Line Tools selected, `swift test` fails on a cold build (`TestingMacros` plugin not found) and passes on a warm one. `scripts/check.sh ios` therefore requires Xcode selected with `xcode-select`.
- The test-file `ask` rules cover Claude's file tools only; a Bash command that writes a test file isn't caught, and `bypassPermissions` mode skips the prompt.
- Gemini free-tier limits and model names change; check https://ai.google.dev/gemini-api/docs/models when an AI call fails with 404 or 429.
- `check_household_has_owner` raises English text instead of a stable code; [ADR-0017](adr/0017-business-rules-in-postgres.md) wants codes.
- "Membership", now on the glossary's _Avoid_ list, is still in [user-lifecycle.md](domain/user-lifecycle.md), SQL comments and test descriptions (`supabase/schemas/households/policies.sql`, `supabase/tests/`), and the policy name "members read their households' memberships", which needs a migration to rename. `scripts/check_glossary.ts` doesn't read any of these.
- #6 to #10 were written before ADR-0021 and lost their `ready-for-agent` label; review each against its spec before its milestone starts. #7 still puts onboarding right after sign-in.
- Open questions with no issue yet: who saves foods and products looked up from USDA or Open Food Facts (F03, F04); who deletes capture photos after confirmation (F03); how recipe import converts units now that conversion is a Postgres rule (F04).

## Done log

One line each: what changed and where its details are.

- 2026-12-29: Retro on #11: CI reruns a job that got no runner (`rerun.yml`) and reserves Supabase's ports; the definition of done covers review notes in the PR and removing worktrees.
- 2026-12-28: #11, app half: the app opens on the calendar in `PlanFeature`, three days on an hour grid, and a tap on an empty slot adds a meal ([worked example](architecture.md#worked-example-copy-last-weeks-plan)).
- 2026-12-28: #11, database half: `meals`, `meal_dishes` and `save_meal`, the only way to write them ([F05](features/F05-weekly-meal-prep-calendar.md#api)).
- 2026-12-26: #52 the calendar's layout is chosen: an hour grid with day, 3 days and week ([F05](features/F05-weekly-meal-prep-calendar.md#layout)). The prototype is not kept in the repo.
- 2026-12-26: The calendar comes first: meals are blocks with a name and a time, and cooking covers them. New milestones M1 to M13 on GitHub, M1 issues rewritten ([ADR-0021](adr/0021-meals-first-cooking-covers-them.md)).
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
