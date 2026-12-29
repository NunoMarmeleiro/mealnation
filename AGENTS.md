# AGENTS.md

## Docs: read before

- **Starting a session** → [docs/progress.md](docs/progress.md), then the next open `ready-for-agent` issue in the current GitHub milestone whose blockers are closed, then its feature spec in [docs/features/](docs/features/README.md).
- **Naming** anything in the domain (entity, table, column, endpoint, Swift type) → [GLOSSARY.md](GLOSSARY.md); never a word from its _Avoid_ lists.
- **Touching data, APIs or AI, or adding a feature** → [docs/architecture.md](docs/architecture.md); [How to add a feature](docs/architecture.md#how-to-add-a-feature) has a worked example.
- **Changing an entity's states** (a meal skipped, a batch's portions, a proposal confirmed) → `docs/domain/<entity>-lifecycle.md`. The first change to an entity's states creates its file: states, allowed transitions, what each transition triggers.
- **Changing architecture or a recorded decision** → [docs/adr/](docs/adr/README.md). A new costly-to-reverse choice gets an ADR from `docs/adr/0000-template.md` first.
- **Reviewing a diff, or writing comments** → [CODING_STANDARDS.md](CODING_STANDARDS.md).
- **Ending a session** → [docs/progress.md](docs/progress.md): a one-line done-log entry and the next step. Post each open question on the issue it blocks; one without an issue goes under "Known gaps and risks".

## Commands

Verified 2026-12-12 on macOS with Xcode 27.2, Docker and an iPhone 16 Pro simulator.

| What | Command (from repo root) |
|---|---|
| Every check: fmt, lint, types, tests, builds | `scripts/check.sh` |
| One or more areas | `scripts/check.sh docs backend db ios` |
| Fast backend loop | `cd supabase/functions/api && deno task check` |
| Fast Swift loop | `cd apps/ios/Packages/MealNationKit && swift test` |
| Regenerate the API contract after a route change | `cd supabase/functions/api && deno task openapi` |
| Regenerate the Xcode project after editing `project.yml` or adding/removing app files | `cd apps/ios && xcodegen generate` |
| Local backend: starts the stack if needed and serves `api`; function output is also in `.logs/api.log` | `scripts/local_backend.sh` |
| Change the database: edit `supabase/schemas/`, then generate the migration and read it | `supabase db schema declarative sync --no-apply --name <name>` |
| Handwritten migration, only for data changes and renames ([ADR-0019](docs/adr/0019-schema-files.md)) | `supabase migration new <name>` |

`scripts/check.sh` is CI: the GitHub workflow (all areas, every PR), the git pre-commit hook (areas of the staged files) and a Claude Code Stop hook (areas of uncommitted changes) run the same script. Enable the hooks in a fresh clone with `git config core.hooksPath .githooks`; a Claude Code session sets it on start. After a branch switch, the post-checkout hook regenerates the Xcode project and says when Supabase needs a restart and `supabase db reset`.

Enforced by `.claude/settings.json`, not by these notes: pushing to `main` and `git commit --no-verify` are blocked (permission rules plus the `scripts/claude_guard_git.ts` hook); editing test files asks the user first. Work on a branch and open a PR. A missing prerequisite (Xcode selected with `xcode-select`, Docker running, the simulator in `IOS_SIMULATOR`) is a failure; report it and let the user fix the machine. One exception: when the installed Supabase CLI is newer than the version in `ci.yml`, raise that version in a commit of its own. The `db` area runs `supabase db reset`, which wipes the local database. In a linked git worktree it starts a Supabase stack of its own (own project id and ports) and removes it afterwards, so the main checkout's data is safe; any other `supabase` command you run in a worktree still acts on the main checkout's stack.

## Conventions

- Stock changes only through rows inserted in `stock_movements` (the ledger); `stock_items.quantity` is derived from it.
- Every table has RLS enabled with policies scoped to the caller's household. `supabase/tests/rls_test.sql` enforces this.
- Every table and view in `public` grants `authenticated` only what the app needs, in its schema file, and `anon` nothing. `supabase/tests/grants_test.sql` enforces this.
- Units are canonical: g, ml, `unit`. Nutrients are per 100 g (or 100 ml). The server converts other units.
- Swift enum raw values in a feature's `Domain/` folder equal the Postgres enum labels; change both together.
- AI output is parsed by a Zod schema and returned as a **proposal**. After the user reviews and confirms it, a Postgres function saves it.
- Feature code asks for a model by task (`modelFor("receipt")`). A new task goes in `AI_TASKS` and `supabase/functions/.env.example`.
- Secrets live in `supabase/functions/.env` and `apps/ios/Config/Secrets.xcconfig` (gitignored). The app holds only the Supabase URL and publishable key.
- Generated files are rebuilt by their command: `contracts/openapi.json`, `apps/ios/MealNation.xcodeproj`, `apps/ios/MealNation/Info.plist`.
- Change behaviour freely: there are no users yet, so backward compatibility is not a constraint.

## Module boundaries

- **Postgres** is the source of truth. Every business rule lives there (stock maths, nutrition, unit conversion, coverage, shopping suggestions), in the first tool that can express it: constraint, RLS or grant, view, function, trigger ([where a rule goes](docs/architecture.md#where-a-rule-goes)).
- **Schemas**: `public` holds what clients may use; `private` holds helpers and trigger functions.
- **Client → Postgres** (supabase-swift) for reads and simple single-table writes under RLS. An action that involves a decision or several tables is a Postgres function called by RPC; direct writes to the columns it controls are revoked.
- **Client → `api` Edge Function** only for what calls an LLM or external service. It makes no business decisions and returns proposals. Every route except `/api/health` and `/api/openapi.json` sits behind the auth middleware and uses the caller-scoped client. Any use of the admin client carries a comment saying why.
- **`api` owns the contract**: routes are Zod-defined in `app.ts`; clients generate from `contracts/openapi.json`.
- **iOS app target is a shell** (`MealNationApp`, `RootView`). All other Swift code lives in `MealNationKit`, one SPM target per feature plus shared targets such as `SupabaseBackend`, the only one that knows supabase-swift.
- **iOS features**: View → `…ViewModel` → repository protocol owned by the feature, implemented in `SupabaseBackend`. Each feature owns its types, errors and protocols in its `Domain/` folder and its screens in `UI/`; what no feature owns goes in a `Common` target ([ADR-0020](docs/adr/0020-boundaries-own-their-domain.md)). Features don't import each other, except for the domain types another one owns, such as `Food`; the shell connects them ([iOS app](docs/architecture.md#ios-app)).

## Definition of done

- The feature spec's acceptance criteria are met and ticked.
- New behaviour has tests: Swift Testing in `MealNationKit`, `deno test` beside the code in `supabase/functions/api`, pgTAP in `supabase/tests/` for schema, RLS and stock maths.
- `scripts/check.sh` is green for every area you touched.
- Your report lists what you verified, what you could not, and why.
- The PR body names the last commit a code review covered, or says there was none, and lists the findings left open.
- Every worktree made for the task, by you or a subagent, is removed once its commits are pushed: `git worktree remove <path>`. If that refuses, the worktree holds unsaved work: keep it and report it.

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues on this repo, worked with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default triage labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
