# Progress

Read this first in every session. Update it when you finish a task: tick the milestone item, add a line to the done log, and set the next step.

## Current focus

**M1: Auth + schema + stock manager**: start with [F01](features/F01-onboarding-diet-profile.md) (auth, profile, household trigger), then [F02](features/F02-stock-manager.md).

Next concrete step: write the first migration (`households`, `household_members`, `profiles`, enums `stock_location` / `measure_unit` / `diet_type`, RLS helper `household_ids_for`) with SQL tests, then wire `supabase-swift` and email OTP sign-in in the app.

## Milestones

- [x] **M0 Foundations**: docs, ADRs, walking skeleton, CI
- [ ] **M1** Auth + schema + stock manager with movement ledger (F01, F02)
  - [ ] First migration + RLS + SQL tests
  - [ ] `supabase-swift` client, email OTP sign-in
  - [ ] `APIClient` target with `swift-openapi-generator` on `contracts/openapi.json`
  - [ ] Auth middleware on the `api` function (Hono bridge from `@supabase/server`)
  - [ ] Stock list, add/adjust/move/waste/undo, use-soon and running-low sections
  - [ ] Seed of common foods
- [ ] **M2** Barcode scan + Open Food Facts (F03, part)
- [ ] **M3** Recipe import via URL and share extension (F04)
- [ ] **M4** "What can I make?" + cook & deduct with adjustments (F05 coverage, F07)
- [ ] **M5** Meal plan + shopping list (F05, F08)
- [ ] **M6** AI photo and receipt stock capture (F03)
- [ ] **M7** Nutrition targets + dashboard (F09)
- [ ] **M8** AI plan generation, recipe generation, prep sessions (F04, F05, F06)
- [ ] **M9** Households and sharing (F10)
- [ ] **M10** Android client (Kotlin + Compose)

## Known gaps and risks

- With only Command Line Tools selected, `swift test` fails on a cold build (`TestingMacros` plugin not found) and passes on a warm one. `scripts/check.sh ios` therefore requires Xcode selected with `xcode-select`.
- The CI `db` and `ios` jobs have not run on GitHub yet. `ios` now runs on every PR (free while the repo is public).
- `main` has no GitHub branch protection yet, so a push from outside Claude Code (or `git push --no-verify` by hand) is not blocked server-side. Protect `main` and require the CI `check` job.
- The test-file `ask` rules cover Claude's file tools only; a Bash command that writes a test file isn't caught, and `bypassPermissions` mode skips the prompt.
- Gemini free-tier limits and model names change; check https://ai.google.dev/gemini-api/docs/models when an AI call fails with 404 or 429.

## Done log

- 2026-12-12: Guardrails as checks. Git pre-commit hook `.githooks/pre-commit` runs `scripts/check.sh` on the staged areas (`scripts/changed_areas.sh`, shared with the Stop hook). `.claude/settings.json` denies pushes to `main` and `--no-verify` commits (rules plus PreToolUse hook `scripts/claude_guard_git.ts`, tested), asks before editing test files, and sets `core.hooksPath` on session start. CI runs all four areas, iOS included, on every PR, and has a single `check` status job.

- 2026-12-12: Single check command `scripts/check.sh` (docs, backend, db, ios) used by CI and a Claude Code Stop hook (`scripts/claude_stop_check.sh`); `deno task openapi:check` for contract drift; tests for the Edge Function entry point, `modelFor` provider wiring and `.env.example` coverage; pgTAP guard that every public table has RLS and a policy; AGENTS.md trimmed to commands, conventions, boundaries and definition of done.
- 2026-12-12: M0. Stack chosen and recorded (ADR-0001…0014); architecture, feature specs F01–F10, AGENTS.md/CLAUDE.md; Edge Function `api` with `/health`, `/openapi.json`, AI model registry and tests (`deno task check` green); contract exported to `contracts/openapi.json`; XcodeGen project with 5-tab shell and `MealNationKit/Domain`; CI for backend, docs and opt-in iOS.
