# Architecture

How MealNation is built and why. Decisions are recorded in [adr/](adr/README.md); this document is the current picture. When they disagree, the newest accepted ADR wins, and this document gets fixed.

## Product priorities

1. **Meal calendar** (the core): meals as blocks of time, each made of dishes that are just names at first.
2. **Cooking ahead**: prep sessions and ready portions that cover those meals.
3. **Recipes, then stock**: what a dish is made of, and which ingredients are at home.
4. **Everything else builds on these**: coverage, cook & deduct, shopping list, nutrition, AI capture and generation.

Rule: the calendar never requires recipes, a diet profile or stock. A household that does not track stock still gets a working calendar, prep sessions and batches; stock enriches the plan (coverage, deductions, shopping net of stock) when it is there. A household tracks stock once it adds its first stock item (`households.tracks_stock`, set by `record_stock_movement`) ([ADR-0021](adr/0021-meals-first-cooking-covers-them.md)).

## System overview

```mermaid
flowchart LR
  subgraph Device["iPhone (SwiftUI)"]
    UI[Feature screens] --> Kit[MealNationKit]
    Kit --> SB[supabase-swift]
    Kit --> API[Generated OpenAPI client]
    Kit --> Cache[(SwiftData cache)]
    Cam[VisionKit barcode scanner] --> Kit
  end

  subgraph Supabase["Supabase (free tier)"]
    Auth[Auth]
    PG[(Postgres + RLS)]
    Store[Storage: photos]
    EF["Edge Function 'api' (Deno, Hono)"]
  end

  SB -->|tables, views, functions| PG
  SB --> Auth
  SB -->|upload| Store
  API -->|AI + external data| EF
  EF --> PG
  EF --> Store
  EF --> LLM["LLM providers via AI SDK<br/>(Gemini / Claude / OpenAI)"]
  EF --> OFF[Open Food Facts]
  EF --> USDA[USDA FoodData Central]
  EF --> Web[Recipe web pages]
```

| Component | Tech | Responsibility |
|---|---|---|
| iOS app | Swift 6, SwiftUI, `@Observable`, iOS 18+ | Screens (weekly calendar first), camera and barcode capture, review screens for AI proposals, offline cache |
| `MealNationKit` | Local Swift package | All app code except the app shell: `Session` (sign-in), `Households` (which household the app shows), `PlanFeature` (the calendar), `Settings`, `Common` (what no feature owns), `APIClient` and `SupabaseBackend` now; later one module per feature |
| Postgres | Supabase | Source of truth; all business rules; RLS isolates households |
| Edge Function `api` | Deno + Hono + `@hono/zod-openapi` | AI and external data lookups, returned as proposals; contract owner |
| Android app (M13) | Kotlin + Jetpack Compose | Same API contract and same Supabase tables |

## Request paths

Two paths, chosen by what the operation does ([ADR-0017](adr/0017-business-rules-in-postgres.md)):

1. **Direct (supabase-swift → Postgres)**: everything that only touches our own data. Reads and simple single-table writes are protected by constraints and RLS: reading the week's meals, editing a diet profile. An action that involves a decision or several tables is a Postgres function called by RPC: `save_meal`, `record_stock_movement`, `save_recipe`, cooking with deductions.
2. **API (`/functions/v1/api/*`)**: anything that calls an LLM or an external service: importing a recipe, generating a plan or a prep timeline, scanning a photo. It makes no business decisions and returns proposals; saving a confirmed proposal takes path 1.

One exception: `GET /api/me` (#5) is a plain read kept as the deliberate probe of the API path (token, auth middleware, caller-scoped client, generated client). Plain reads take path 1; don't copy it.

Every API route except `/api/health` and `/api/openapi.json` sits behind the Supabase auth middleware, so `c.var.supabase` is the caller-scoped client and RLS still applies. Use the Hono bridge from the [@supabase/server framework guide](https://supabase.com/docs/reference/server/frameworks#hono) (`toHono([withRequiredClaims(), withSupabaseClient()])`, copied into `supabase/functions/api/hono_bridge.ts`); register public routes above it in `app.ts`, because Hono applies middleware only to routes registered after it. The admin client is only for work that truly needs to bypass RLS, with a comment saying why.

## Where a rule goes

Every business rule lives in Postgres. Use the first tool that can express it:

| Tool | For |
|---|---|
| Type, primary key, foreign key, `not null`, `check`, unique | What must always be true |
| RLS policies and grants | Who may read or change it |
| View | A calculated value |
| Function | A user action that involves a decision or several tables |
| Trigger | A reaction that must happen whoever writes; used sparingly |

Once an action has a function, direct writes to the columns it controls are revoked, so no client can bypass the rule. The rules for functions with definer rights, for names and for the `public` and `private` schemas are in [ADR-0017](adr/0017-business-rules-in-postgres.md).

A refused action raises a stable code as the exception's message, with developer detail beside it:

```sql
raise exception 'not_enough_portions' using detail = 'batch has 2 portions left, 3 requested';
```

`SupabaseBackend` turns the code into a Swift error and the ViewModel chooses the words, so the user never sees database text.

## iOS app

```
View → ViewModel → repository protocol ← SupabaseBackend → Postgres
       (inside a feature module)         (one module, a folder per feature)
```

[ADR-0018](adr/0018-ios-feature-modules.md) and [ADR-0020](adr/0020-boundaries-own-their-domain.md) have the rules. Each feature module is one boundary:

```
Settings/
├── Domain/   Profile, Member, ProfileRepository, ProfileError
└── UI/       SettingsView, ProfileViewModel
```

For a reader who knows Java or C#:

| Here | Closest equivalent |
|---|---|
| Module (a target in `MealNationKit`) | A .NET project or Maven module; the compiler enforces its dependencies |
| `UI/` in a feature | Presentation and application layers together: a ViewModel is the application service of one screen |
| View (SwiftUI) | A template that redraws itself when the state it reads changes |
| `…ViewModel` (`@Observable`) | A WPF ViewModel, without writing `INotifyPropertyChanged` by hand: one screen's state and actions |
| `…Store` | A singleton service holding app-wide state: `SessionStore` the session, `HouseholdStore` the current household |
| `Domain/` in a feature | The domain layer of one module in a modular monolith |
| Repository protocol | A repository interface, declared by the feature that uses it |
| `SupabaseBackend` | The infrastructure project that implements those interfaces |
| App shell (`MealNationApp`, `RootView`) | `Program.cs` or a Spring configuration class: it builds the objects and passes them in, with no DI container |

When the session ends, `SessionStore` hears it and the shell shows sign-in, so a feature never handles "signed out" (ADR-0018).

There is no controller or service layer of ours between the app and the database. Supabase exposes tables, views and functions in `public` as a REST API; supabase-swift calls it with the user's token. RLS then works like a `where` clause that Postgres adds to every query for that user.

## Contract

`supabase/functions/api/app.ts` defines routes with Zod schemas → `deno task openapi` writes `contracts/openapi.json` → the iOS `APIClient` module generates its client at build time with Apple's `swift-openapi-generator` plugin, from a symlink to that file, so there is no second copy (Xcode asks once to trust the plugin; `scripts/check.sh` passes `-skipPackagePluginValidation`) → Android generates from the same file. CI fails if the committed contract is stale ([ADR-0007](adr/0007-contract-first-openapi.md)).

## Data model

Domain terms are defined in [GLOSSARY.md](../GLOSSARY.md); use them exactly in code, specs and prompts. This section maps them to the schema.

### Tables (target schema, built from M1 on)

```mermaid
erDiagram
  households ||--o{ household_members : has
  profiles ||--o{ household_members : joins
  profiles ||--|| diet_profiles : has
  profiles ||--|| nutrition_targets : has
  foods ||--o{ products : "branded as"
  profiles ||--o{ recipes : authors
  recipes ||--o{ recipe_ingredients : lists
  foods ||--o{ recipe_ingredients : uses
  households ||--o{ prep_sessions : schedules
  prep_sessions ||--o{ batches : produces
  recipes |o--o{ batches : "cooked as"
  households ||--o{ meals : plans
  meals ||--|{ meal_dishes : "made of"
  batches |o--o{ meal_dishes : covers
  recipes |o--o{ meal_dishes : "tells how to make"
  households ||--o{ stock_items : owns
  foods ||--o{ stock_items : "is of"
  stock_items ||--o{ stock_movements : "changed by"
  households ||--o{ cook_events : records
  prep_sessions ||--o{ cook_events : "finished by"
  cook_events ||--o{ stock_movements : writes
  households ||--o{ shopping_list_items : lists
  profiles ||--o{ intake_logs : logs
```

Conventions:

- Every household-owned table has `household_id` and an RLS policy `household_id in (select private.household_ids_for((select auth.uid())))`. Policy helpers and trigger functions belong in the `private` schema, which the Data API does not expose.
- A new table or view in `public` grants nothing (`supabase/schemas/grants.sql`). Beside its policies, grant `authenticated` only the actions the app needs, and never grant `anon`; `supabase/tests/grants_test.sql` guards this.
- Trigger functions that write or read public tables are `security definer` with `set search_path = ''`. They also run as roles that cannot touch public tables: the auth server confirms an email as `supabase_auth_admin`, and Studio or the admin API deletes an auth user as the auth admin role.
- Recipes are not household-owned: a recipe has an author (`author_id`, set null when the author is purged) and is visible to members of the author's households. Only the author edits or deletes it.
- Deletes are soft with a 30-day grace period, restorable only by the user who deleted ([ADR-0016](adr/0016-soft-delete-with-grace-period.md)); RLS and views hide deleted rows.
- Quantities are `numeric` in canonical units (`measure_unit` enum: `g`, `ml`, `unit`). Nutrients are stored per 100 g (or 100 ml) in a `jsonb` keyed by nutrient code, plus real columns for kcal and macros for fast sums.
- `stock_items.quantity` is maintained by a trigger on `stock_movements` insert ([ADR-0009](adr/0009-stock-ledger.md)). Clients insert movements through `record_stock_movement(...)`; they never update quantity directly.
- A batch's portions left is derived (its portions − the portions booked by meals that are not skipped or deleted), never stored by clients.
- Enums shared with clients (`stock_location`, `measure_unit`, `diet_type`, and `meal_type`, `dish_source` and `fixed_point` from M1) must match the raw values of the Swift enum in the owning feature's `Domain/` folder (a `DatabaseEnumContractTests` suite per feature guards the Swift side).
- Timestamps are `timestamptz`; dates the user thinks of as days (expiry, eat-by, plan date) are `date`. Meals and prep sessions pair that `date` with a wall-clock `time`, so 14:00 stays 14:00 in any time zone.

## How to add a feature

Work from the database up: each step can be tested before the next one starts.

1. **Database**: in the boundary's folder under `supabase/schemas/`, the tables, constraints, RLS policies and grants, then views and functions for the rules. Generate the migration from them ([ADR-0019](adr/0019-schema-files.md)). Test it with pgTAP as a signed-in user.
2. **Feature module, `Domain/`**: the types, the feature's error and the repository protocol. No UI or Supabase imports.
3. **Feature module, `UI/`**: the ViewModel and the View. Test the ViewModel with a fake repository.
4. **`SupabaseBackend`**: a folder for the feature that implements the protocol and maps rows and error codes.
5. **App shell**: create the repository with the shared connection, pass it to the ViewModel and show the View.

A feature that needs AI or an external service also gets an `api` route, see [AI pipeline](#ai-pipeline).

### Worked example: copy last week's plan

> **Partly built.** The tables `meals` and `meal_dishes`, `PlanFeature` with its calendar, `WeekPlanRepository` and `SupabaseWeekPlanRepository` exist (#11). `copy_week` and everything about copying below arrive with #13. That code is a sketch of the pattern, not the final design.

The user taps "Copy last week" in the week view:

| Step | Where | What happens |
|---|---|---|
| 1 | `CalendarView` in `PlanFeature` | The button calls `viewModel.copyLastWeek()`. No logic here. |
| 2 | `CalendarViewModel` in `PlanFeature` | Calls the repository, then reloads the week or sets an error message. |
| 3 | `WeekPlanRepository` in `PlanFeature` | The protocol: what the screen needs, in domain types. |
| 4 | `SupabaseWeekPlanRepository` in `SupabaseBackend` | Sends `POST /rest/v1/rpc/copy_week` through supabase-swift, and translates errors. |
| 5 | `copy_week` in Postgres | Checks that the user is a member of the household, then copies the rows in one transaction. |

**Database.** Copying a week is a user action over many rows in two tables that must all succeed or fail together, so it is a function (shortened here: the real one copies every column and leaves out deleted meals):

```sql
create function public.copy_week(household_id uuid, from_week date, to_week date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from private.household_ids_for((select auth.uid())) as h (id)
    where h.id = copy_week.household_id
  ) then
    raise exception 'not_a_household_member';
  end if;

  -- A retry after a lost response finds the copied meals and stops here.
  if exists (
    select 1 from public.meals m
    where m.household_id = copy_week.household_id
      and m.date >= to_week and m.date < to_week + 7
  ) then
    raise exception 'week_not_empty' using detail = 'the target week already has meals';
  end if;

  with originals as materialized (
    select m.*, gen_random_uuid() as copy_id
    from public.meals m
    where m.household_id = copy_week.household_id
      and m.date >= from_week and m.date < from_week + 7
  ), copies as (
    insert into public.meals (id, household_id, date, eats_at, eat_minutes)
    select o.copy_id, o.household_id, o.date + (to_week - from_week), o.eats_at, o.eat_minutes
    from originals o
  )
  insert into public.meal_dishes (household_id, meal_id, position, name, source)
  select o.household_id, o.copy_id, d.position, d.name, d.source
  from originals o join public.meal_dishes d on d.meal_id = o.id;
end;
$$;

revoke execute on function public.copy_week(uuid, date, date) from public, anon;
grant execute on function public.copy_week(uuid, date, date) to authenticated;
```

Users may only read both tables, because a direct write could leave a meal without a dish. So this function, like `save_meal`, runs with definer rights, which bypass RLS, and checks the household itself. The database creates these rows, so app-generated IDs cannot stop a retry from copying the week twice; the check for a filled week does. The real function (#13) also lets the user add to or replace a filled week, so it needs another way to recognise a retry.

**Feature module.** The protocol and the ViewModel know nothing about Supabase:

```swift
public protocol WeekPlanRepository: Sendable {
  func meals(householdID: UUID, days: ClosedRange<Day>) async throws(WeekPlanError) -> [Meal]
  func copyWeek(householdID: UUID, from: Day, to: Day) async throws(WeekPlanError)
}

public enum WeekPlanError: Error, Equatable, Sendable {
  case weekNotEmpty
  case request(RequestFailure)  // from Common: offline, server unreachable or failed
}

// In CalendarViewModel, an @MainActor @Observable class:
public func copyLastWeek() async {
  do throws(WeekPlanError) {
    try await repository.copyWeek(householdID: householdID(), from: lastWeek, to: week)
    await load()
  } catch {
    switch error {
    case .weekNotEmpty:
      await load()
      errorMessage = "This week already has meals."
    case .request(let failure):
      errorMessage = failure.message(couldNot: "copy last week")
    }
  }
}
```

The View shows that state and passes on taps. `.task` runs each time the screen appears, and with an `id` also when that changes, so it always reloads:

```swift
// In CalendarView:
HourGrid(viewModel: viewModel) { newMeal = NewMeal(eatsAt: $0) }
  .task(id: viewModel.leadingDay) { await viewModel.load() }
  .toolbar { Button("Copy last week") { Task { await viewModel.copyLastWeek() } } }
```

**`SupabaseBackend`.** The only place that knows the function's name and its codes:

```swift
func copyWeek(householdID: UUID, from: Day, to: Day) async throws(WeekPlanError) {
  do {
    // Private Encodable type with the SQL parameter names; its days are "yyyy-MM-dd" strings.
    let params = CopyWeekParams(householdID: householdID, from: from.text, to: to.text)
    try await supabase.rpc("copy_week", params: params).execute()
  } catch let error as PostgrestError where error.message == "week_not_empty" {
    throw .weekNotEmpty
  } catch {
    throw .request(RequestFailure(error))
  }
}
```

`RequestFailure` reads the errors of every client, so a repository catches only the codes its feature names. A direct read, such as `meals`, also turns off supabase-swift's retries; otherwise it takes about 7 seconds to say the device is offline:

```swift
try await supabase.from("meals").select("*, meal_dishes(*)").retry(enabled: false).execute().value
```

`Day` and `TimeOfDay` are `PlanFeature`'s own wall-clock types, with no time zone, and travel as text. supabase-swift sends a plain `Date` as a UTC timestamp, so midnight in a Portuguese summer would reach a SQL `date` as the day before. Only "now" starts from an instant; pickers and formats use a `Date` in GMT, never the phone's zone.

**App shell.** It creates `SupabaseWeekPlanRepository` with the shared connection and passes it to the ViewModel, with a closure that asks `HouseholdStore` for the signed-in user's household: `PlanFeature` may not import `Households`' store. Once recipes exist (M4), it also passes in their picker, because `PlanFeature` may not import that module.

**Tests.** pgTAP: the copy lands on the same weekdays and times, a second copy adds nothing, and a user cannot copy another household's week. Swift Testing with a fake repository: after `copyLastWeek()` the ViewModel shows the new meals, or the right message.

## AI pipeline

All AI runs in the Edge Function through the Vercel AI SDK ([ADR-0006](adr/0006-provider-agnostic-ai.md)).

1. A route receives input (plan request, URL, image path in Storage).
2. Deterministic sources come first: JSON-LD for recipes, barcode → Open Food Facts, USDA for nutrients. The LLM fills only the gaps.
3. Call `generateText({ model: modelFor("<task>"), output: Output.object({ schema }) })`. Schemas live next to the route and double as the OpenAPI response schema.
4. Map LLM names to known Foods (exact match, then fuzzy search, then "new food" flagged for review).
5. Return a **proposal**. The client shows a review screen, and once the user confirms, the app calls a Postgres function that saves it.

Model choice per task is configuration (`AI_MODEL_<TASK>`, default `AI_MODEL_DEFAULT`) in `supabase/functions/api/ai/models.ts`. Feature code names a task, never a model. Development defaults to Gemini's free tier.

## Nutrition

- Sources: USDA FoodData Central for generic foods (good micronutrient coverage), Open Food Facts for packaged products ([ADR-0010](adr/0010-nutrition-data-sources.md)).
- Recipe nutrition = Σ(ingredient grams × nutrients per 100 g ÷ 100) ÷ portions, computed in SQL so every client gets the same answer.
- Vegan/vegetarian checks compare intake over a rolling 7 days against the targets for the watched micronutrients and flag gaps with food suggestions.

## Offline

Online-first. The app caches the current week's calendar, the stock list and the active shopping list in SwiftData and queues shopping check-offs made offline, replaying them on reconnect ([ADR-0013](adr/0013-online-first-offline-cache.md)). The cache will be its own module behind the repository protocols, so ViewModels learn only that data may be out of date. Full offline sync is out of scope until it is needed.

## Security

- The iOS app ships only the Supabase URL and publishable key. LLM, USDA and other keys exist only as Edge Function secrets.
- RLS is enabled on every table; a table without policies and grants is incomplete. `anon` can read no table.
- User photos go to a private Storage bucket with paths under `household_id/`, readable only by members. The scanning flow deletes them after confirmation unless the user keeps them.
- Prompts treat fetched web pages and OCR text as data. Output is always schema-validated and always reviewed by the user.

## Environments and cost

| Environment | What | Cost |
|---|---|---|
| Local | `scripts/local_backend.sh` (Docker), iOS Simulator or your iPhone over cable | Free |
| Hosted dev | One Supabase free project (it pauses after 7 days without activity; resume it from the dashboard) | Free |
| Device | Free Apple personal team: apps signed for 7 days, no Sign in with Apple, no TestFlight | Free; $99/yr unlocks TestFlight and Sign in with Apple |
| AI | Gemini free tier (rate-limited) by default; paid providers by config | Free in development |
