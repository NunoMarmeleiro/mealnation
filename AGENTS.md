# AGENTS.md

## Engineering principles

- Do not preserve backward compatibility.
- Choose the simplest implementation that fully meets the current requirements.
- Prefer established, well-maintained libraries over custom implementations.
- Fix the cause, not the symptom.
- Suggest best practices, even if they may require refactoring.
- Prefer retrieval over pre-training.
- Keep changes focused on the requested task.
- Make behavior-changing assumptions explicit.
- Report what you verified and what you could not verify.

## Product

MealNation saves time on food for busy people. A pantry/fridge/freezer **stock manager** is the core. On top of it you plan and batch-prep meals from what you have, choose what to buy, deduct stock when you cook (correcting what was actually used), and track nutrition (macros for gym-goers, micronutrient gaps for vegans and vegetarians). AI handles the tedious parts, and the user confirms every AI proposal before it changes data.

Product spine: **Stock ⇄ Plan → (Shop if needed) → Cook (deduct and adjust) → Track**.

## Where things are

| Read this | When |
|---|---|
| [docs/progress.md](docs/progress.md) | At the start of every task: current milestone, next work, known gaps |
| [docs/architecture.md](docs/architecture.md) | Before touching data, APIs, AI or module boundaries: components, glossary, data model, AI pipeline, security |
| [docs/features/](docs/features/README.md) | Before building or changing a feature: its spec and acceptance criteria |
| [docs/adr/](docs/adr/README.md) | Before replacing a library, platform or pattern, and when you make a decision that is costly to reverse |

Code: `apps/ios` (SwiftUI app + `MealNationKit` SPM package), `supabase` (Postgres migrations, Edge Function `api`), `contracts/openapi.json` (generated API contract).

## Workflow (AI SDLC)

1. **Orient**: read `docs/progress.md` and the feature spec the task belongs to. Done when you can name the feature ID and the acceptance criteria in scope.
2. **Refine**: if the spec is vague or wrong for the task, update its acceptance criteria first and state the assumptions. Done when every criterion is testable.
3. **Plan**: list the files, migrations and contract changes. A new costly-to-reverse choice gets an ADR (copy `docs/adr/0000-template.md`).
4. **Test first**: write failing tests for the acceptance criteria (Swift Testing in `MealNationKit`, `deno test` in `supabase/functions/api`, pgTAP SQL tests in `supabase/tests/` for schema, RLS and stock maths).
5. **Implement** until the tests pass.
6. **Verify**: run every check in [Commands](#commands) that covers what you touched. Done when each check is green, or the report says which check could not run and why.
7. **Record**: set the feature's status and tick its criteria, update `docs/progress.md` (done log + next), and report what you verified and what you could not verify.

## Commands

| Area | Command (run from repo root unless noted) |
|---|---|
| Docs links | `deno run --allow-read scripts/check_links.ts` |
| Backend checks | `cd supabase/functions/api && deno task check` (fmt check, lint, type check, tests) |
| API contract | `cd supabase/functions/api && deno task openapi` regenerates `contracts/openapi.json` |
| Local backend | `supabase start` (needs Docker), `supabase functions serve api`, `supabase db reset` reapplies migrations + seed |
| New migration | `supabase migration new <name>` |
| SQL tests (pgTAP) | `supabase test db` (needs `supabase start`) |
| iOS project | `cd apps/ios && xcodegen generate` (after any change to `project.yml` or added files) |
| iOS tests | `cd apps/ios && xcodebuild test -project MealNation.xcodeproj -scheme MealNation -destination 'platform=iOS Simulator,name=iPhone 16 Pro'` |
| iOS package tests (fast) | `cd apps/ios/Packages/MealNationKit && swift test` (needs Xcode, not just Command Line Tools) |
| Swift format | `swift format lint -r apps/ios/MealNation apps/ios/Packages` (config: `apps/ios/.swift-format`) |

## Rules

- **Secrets** live in `supabase/functions/.env` and `apps/ios/Config/Secrets.xcconfig`, both gitignored; commit only the `*.example` files. The iOS app holds only the Supabase URL and publishable key; every LLM and third-party key stays on the server.
- **Schema** changes go in a new migration file. Every table has RLS enabled, with policies scoped to the user's household.
- **Stock** changes only by inserting rows in `stock_movements` (the ledger); `stock_items.quantity` is derived from it.
- **AI** output is parsed through a Zod schema, and an AI proposal reaches stock, plans or lists only after the user confirms it on a review screen. Pick models through `ai/models.ts` by task name; leave model IDs out of feature code.
- **Shared logic** (nutrition maths, stock coverage, unit conversion, plan → shopping suggestions) lives on the server or in SQL so iOS and Android share it. Clients render and collect input.
- **Generated files** are rebuilt by their command: `apps/ios/MealNation.xcodeproj`, `contracts/openapi.json`, generated Swift clients.
- **Units** are canonical: mass in g, volume in ml, countable in `unit`; nutrients per 100 g (or per 100 ml).

## Definition of Done

- [ ] Acceptance criteria in the feature spec are met and ticked
- [ ] Tests cover the new behaviour; all checks for touched areas are green
- [ ] New tables have RLS policies and a migration; `supabase db reset` succeeds
- [ ] `contracts/openapi.json` regenerated if the API changed
- [ ] ADR added for any new costly-to-reverse decision
- [ ] `docs/progress.md` updated
- [ ] Final report lists what was verified and what could not be verified
