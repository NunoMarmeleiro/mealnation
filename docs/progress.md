# Progress

Read this first in every session. Update it when you finish a task: tick the milestone item, add a line to the done log, and set the next step.

## Current focus

**M1: Auth + recipes + weekly meal-prep calendar**: start with [F01](features/F01-onboarding-diet-profile.md) (auth, profile, household trigger, foods seed), then manual recipes ([F04](features/F04-recipes.md)) and the week calendar with planned meals ([F05](features/F05-weekly-meal-prep-calendar.md)). The meal-prep calendar is the core; stock comes in M4 ([ADR-0015](adr/0015-meal-prep-core-batches.md)).

Next concrete step: #5 (authenticated API path and generated client), then #6 (common foods catalogue) and #7 (diet profile onboarding); each adds its own tables to the schema files with pgTAP tests. By hand: type a code from Mailpit (http://127.0.0.1:54324) into the simulator once to confirm the UI path, then tick the OTP criterion in F01 and the M1 sign-in item.

## Milestones

- [x] **M0 Foundations**: docs, ADRs, walking skeleton, CI
- [ ] **M1** Auth + recipes + weekly meal-prep calendar (F01, F04 manual, F05)
  - [x] First migration + RLS + SQL tests (profiles, households, memberships; later tables arrive with their issues)
  - [ ] `supabase-swift` client, email OTP sign-in (done in #4 except the hand check: typing a code into the simulator)
  - [ ] `APIClient` target with `swift-openapi-generator` on `contracts/openapi.json`
  - [ ] Auth middleware on the `api` function (Hono bridge from `@supabase/server`)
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

- The end-to-end sign-in test (`SupabaseBackendTests`) runs only with `SUPABASE_INTEGRATION=1 swift test` against a running local stack; `scripts/check.sh` and CI skip it. The hosted project needs `enable_confirmations` on and the code email templates set in the dashboard.
- With only Command Line Tools selected, `swift test` fails on a cold build (`TestingMacros` plugin not found) and passes on a warm one. `scripts/check.sh ios` therefore requires Xcode selected with `xcode-select`.
- The CI `db` and `ios` jobs have not run on GitHub yet. `ios` now runs on every PR (free while the repo is public).
- `main` has no GitHub branch protection yet, so a push from outside Claude Code (or `git push --no-verify` by hand) is not blocked server-side. Protect `main` and require the CI `check` job.
- The test-file `ask` rules cover Claude's file tools only; a Bash command that writes a test file isn't caught, and `bypassPermissions` mode skips the prompt.
- Gemini free-tier limits and model names change; check https://ai.google.dev/gemini-api/docs/models when an AI call fails with 404 or 429.

## Done log

- 2026-12-18: #27 architecture. Business rules live in Postgres ([ADR-0017](adr/0017-business-rules-in-postgres.md), replaces ADR-0008) and the iOS app is built from feature modules ([ADR-0018](adr/0018-ios-feature-modules.md)); [How to add a feature](architecture.md#how-to-add-a-feature) has a worked example. Trigger functions moved to `private`, guarded by pgTAP. The app shell creates the one `SupabaseConnection`; `SignInModel` is now `SignInViewModel`. The end-to-end sign-in test passes. Schema files adopted after a trial kept every permission ([ADR-0019](adr/0019-schema-files.md)): edit `supabase/schemas/`, then generate the migration; `scripts/check.sh db` fails when the two disagree. Left for later: `check_household_has_owner` still raises English text instead of a stable code; `SupabaseSessionClient` still passes on supabase-swift errors. Open questions: what `copy_week` does when the target week has meals (#13); who saves foods and products looked up from USDA or Open Food Facts; who deletes capture photos after confirmation (F03); how recipe import converts units now that conversion is a Postgres rule; which boundary the diet profile belongs to (#7); which module implements a repository that calls `api` (#5).
- 2026-12-15: #4 review fixes. Deleting the auth user of a household of one now works (Studio, admin API, #18's purge): a trigger deletes a household when its last membership goes, and the owner check skips deleted households; a shared household losing its owner still fails until #18 hands over ownership. The app restores the stored session without refreshing it, so an offline launch stays signed in. F01's OTP criterion and the M1 sign-in item are unticked until the simulator hand check is done. `SignInModel` sends and verifies through `SessionStore`; `SignOutButton` has its own file.
- 2026-12-15: #4 sign-in with an email code and a household of one. First migration: `profiles` (nullable name), `households` (no name), `household_members` (`role`, `joined_at`); exactly one owner per household (unique partial index + deferred constraint trigger); trigger on `auth.users` creates profile, household and owner membership when the email is confirmed; `private.household_ids_for()` for RLS; pgTAP for trigger, owner rule and two-user RLS. Local auth now has `enable_confirmations: true` (otherwise GoTrue confirms the email at code request) and a code email template `supabase/templates/sign_in_code.html` (the default mail has only a link; the hosted project needs the same templates). App: MealNationKit targets `Session` (`SessionStore`, `SignInModel`, views; Swift Testing with a fake client) and `SupabaseBackend` (the only supabase-swift user; opt-in `SUPABASE_INTEGRATION=1 swift test` signs in end to end with the code from Mailpit). The deferred owner check must be security definer: the auth server commits as `supabase_auth_admin`, found by that end-to-end test.
- 2026-12-15: Grilled #4 (sign-in and the household of one). Decided: profile, household and owner membership are created when the email is verified, not when a code is requested; profile name nullable, no household name yet; exactly one owner per household, `joined_at` on memberships. Deletes are soft with a 30-day grace period and per-user restore ([ADR-0016](adr/0016-soft-delete-with-grace-period.md)); user states in [domain/user-lifecycle.md](domain/user-lifecycle.md); account deletion is pre-release issue #18. Recipes now have an author and are seen by the author's households, not owned by the household (glossary, architecture, F04, #9 updated).
- 2026-12-13: AGENTS.md opens with a "Docs: read before" map (trigger → doc). Tickets are the `ready-for-agent` GitHub issues; `docs/features/F*.md` stay as per-feature specs. New convention: an entity whose states change gets `docs/domain/<entity>-lifecycle.md` (states, allowed transitions, what each triggers), created by the first ticket that changes them (#12 creates `planned-meal-lifecycle.md`).
- 2026-12-13: M1 broken into 11 tracer-bullet GitHub issues #4–#14 (label `ready-for-agent`, with blocked-by links); work the frontier, starting with #4 (sign-in and the household of one). F05's batch criteria moved to M2 (M1 planned meals are cooked fresh from a recipe) and its terms aligned with the glossary.
- 2026-12-13: Domain glossary `GLOSSARY.md` (accepted term, _Avoid_ synonyms, short definition; no implementation) replaces the term table in architecture.md. Decided: "portion" only (not "serving"), "cook event" is the record of cooking (a prep session is not a cook event), "week plan" is the domain term ("calendar" is the screen), "substitution" not "swap". Older feature specs still say "servings"/"swap"; fix them when each is next touched.
- 2026-12-13: Re-prioritised the product: the weekly meal-prep calendar is the core, stock the second pillar (ADR-0015). Prepared portions are batches, not stock items. Feature specs F05 (weekly calendar) and F06 (prep sessions & batches) rewritten; "What can I make?" split into F11; milestones reordered (calendar M1, prep sessions M2, stock M4). App shell opens on a Plan tab with this week's days.
- 2026-12-12: Guardrails as checks. Git pre-commit hook `.githooks/pre-commit` runs `scripts/check.sh` on the staged areas (`scripts/changed_areas.sh`, shared with the Stop hook). `.claude/settings.json` denies pushes to `main` and `--no-verify` commits (rules plus PreToolUse hook `scripts/claude_guard_git.ts`, tested), asks before editing test files, and sets `core.hooksPath` on session start. CI runs all four areas, iOS included, on every PR, and has a single `check` status job.

- 2026-12-12: Single check command `scripts/check.sh` (docs, backend, db, ios) used by CI and a Claude Code Stop hook (`scripts/claude_stop_check.sh`); `deno task openapi:check` for contract drift; tests for the Edge Function entry point, `modelFor` provider wiring and `.env.example` coverage; pgTAP guard that every public table has RLS and a policy; AGENTS.md trimmed to commands, conventions, boundaries and definition of done.
- 2026-12-12: M0. Stack chosen and recorded (ADR-0001…0014); architecture, feature specs F01–F10, AGENTS.md/CLAUDE.md; Edge Function `api` with `/health`, `/openapi.json`, AI model registry and tests (`deno task check` green); contract exported to `contracts/openapi.json`; XcodeGen project with 5-tab shell and `MealNationKit/Domain`; CI for backend, docs and opt-in iOS.
