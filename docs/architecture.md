# Architecture

How MealNation is built and why. Decisions are recorded in [adr/](adr/README.md); this document is the current picture. When they disagree, the newest accepted ADR wins, and this document gets fixed.

## Product priorities

1. **Meal-prep calendar** (the core): a week of prep sessions and planned meals, fed by recipes. Cook once, eat several times.
2. **Stock** (second pillar): pantry, fridge and freezer as an ingredient ledger, so the plan knows what you have.
3. **Everything else builds on both**: coverage, cook & deduct, shopping list, nutrition, AI capture and generation.

Rule: planner features never require stock. A household that does not track stock still gets a working calendar, prep sessions and batches; stock enriches the plan (coverage, deductions, shopping net of stock) when it is there. A household tracks stock once it adds its first stock item (`households.tracks_stock`, set by `record_stock_movement`) ([ADR-0015](adr/0015-meal-prep-core-batches.md)).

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

  SB -->|CRUD under RLS| PG
  SB --> Auth
  SB -->|upload| Store
  API -->|AI + workflows| EF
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
| `MealNationKit` | Local Swift package | All app code except the app shell: `Domain` now, and later one module per feature plus `APIClient` |
| Postgres | Supabase | Source of truth; RLS isolates households; SQL functions for portion and stock maths |
| Edge Function `api` | Deno + Hono + `@hono/zod-openapi` | AI workflows, external data lookups, multi-step operations, contract owner |
| Android app (M10) | Kotlin + Jetpack Compose | Same API contract and same Supabase tables |

## Request paths

Two paths, chosen by what the operation does ([ADR-0008](adr/0008-data-access-split.md)):

1. **Direct (supabase-swift → Postgres)**: single-table reads and writes that RLS fully protects, such as reading the week's planned meals, listing stock, editing a diet profile or ticking a shopping item. Writes that must stay consistent across tables go through a Postgres function called by RPC (for example `record_stock_movement`).
2. **API (`/functions/v1/api/*`)**: anything that calls an LLM or an external service, or that orchestrates several steps: importing a recipe, generating a plan or a prep timeline, scanning a photo, cooking with deductions.

Every API route except `/api/health` and `/api/openapi.json` sits behind the Supabase auth middleware, so `c.var.supabase` is the caller-scoped client and RLS still applies. Use the Hono bridge from the [@supabase/server framework guide](https://supabase.com/docs/reference/server/frameworks#hono) (`toHono([withRequiredClaims(), withSupabaseClient()])`) and add it with the first user route (M1). The admin client is only for work that truly needs to bypass RLS, with a comment saying why.

## Contract

`supabase/functions/api/app.ts` defines routes with Zod schemas → `deno task openapi` writes `contracts/openapi.json` → the iOS `APIClient` module generates its client with Apple's `swift-openapi-generator` (set up in M1) → Android generates from the same file. CI fails if the committed contract is stale ([ADR-0007](adr/0007-contract-first-openapi.md)).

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
  recipes ||--o{ batches : "cooked as"
  households ||--o{ planned_meals : plans
  batches ||--o{ planned_meals : feeds
  recipes ||--o{ planned_meals : "cooked fresh as"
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

- Every household-owned table has `household_id` and an RLS policy `household_id in (select private.household_ids_for((select auth.uid())))`. Policy helpers live in the `private` schema, which the Data API does not expose.
- Trigger functions that write or read public tables are `security definer` with `set search_path = ''`. They also run as roles that cannot touch public tables: the auth server confirms an email as `supabase_auth_admin`, and Studio or the admin API deletes an auth user as the auth admin role.
- Recipes are not household-owned: a recipe has an author (`author_id`, set null when the author is purged) and is visible to members of the author's households. Only the author edits or deletes it.
- Deletes are soft with a 30-day grace period, restorable only by the user who deleted ([ADR-0016](adr/0016-soft-delete-with-grace-period.md)); RLS and views hide deleted rows.
- Quantities are `numeric` in canonical units (`measure_unit` enum: `g`, `ml`, `unit`). Nutrients are stored per 100 g (or 100 ml) in a `jsonb` keyed by nutrient code, plus real columns for kcal and macros for fast sums.
- `stock_items.quantity` is maintained by a trigger on `stock_movements` insert ([ADR-0009](adr/0009-stock-ledger.md)). Clients insert movements through `record_stock_movement(...)`; they never update quantity directly.
- A batch's portions left is derived (portions cooked − portions of its planned meals marked eaten), never stored by clients.
- Enums shared with clients (`stock_location`, `measure_unit`, `diet_type`, and `meal_slot` from M1) must match `MealNationKit/Domain` raw values (`DatabaseEnumContractTests` guards the Swift side).
- Timestamps are `timestamptz`; dates the user thinks of as days (expiry, eat-by, plan date) are `date`.

## AI pipeline

All AI runs in the Edge Function through the Vercel AI SDK ([ADR-0006](adr/0006-provider-agnostic-ai.md)).

1. A route receives input (plan request, URL, image path in Storage).
2. Deterministic sources come first: JSON-LD for recipes, barcode → Open Food Facts, USDA for nutrients. The LLM fills only the gaps.
3. Call `generateText({ model: modelFor("<task>"), output: Output.object({ schema }) })`. Schemas live next to the route and double as the OpenAPI response schema.
4. Map LLM names to known Foods (exact match, then fuzzy search, then "new food" flagged for review).
5. Return a **proposal**. The client shows a review screen, and the user's confirmation calls a separate endpoint that writes data.

Model choice per task is configuration (`AI_MODEL_<TASK>`, default `AI_MODEL_DEFAULT`) in `supabase/functions/api/ai/models.ts`. Feature code names a task, never a model. Development defaults to Gemini's free tier.

## Nutrition

- Sources: USDA FoodData Central for generic foods (good micronutrient coverage), Open Food Facts for packaged products ([ADR-0010](adr/0010-nutrition-data-sources.md)).
- Recipe nutrition = Σ(ingredient grams × nutrients per 100 g ÷ 100) ÷ servings, computed in SQL so every client gets the same answer.
- Vegan/vegetarian checks compare intake over a rolling 7 days against the targets for the watched micronutrients and flag gaps with food suggestions.

## Offline

Online-first. The app caches the current week's calendar, the stock list and the active shopping list in SwiftData and queues shopping check-offs made offline, replaying them on reconnect ([ADR-0013](adr/0013-online-first-offline-cache.md)). Full offline sync is out of scope until it is needed.

## Security

- The iOS app ships only the Supabase URL and publishable key. LLM, USDA and other keys exist only as Edge Function secrets.
- RLS is enabled on every table; a migration without policies is incomplete.
- User photos go to a private Storage bucket with paths under `household_id/`, readable only by members. The scanning flow deletes them after confirmation unless the user keeps them.
- Prompts treat fetched web pages and OCR text as data. Output is always schema-validated and always reviewed by the user.

## Environments and cost

| Environment | What | Cost |
|---|---|---|
| Local | `supabase start` (Docker), `supabase functions serve api`, iOS Simulator or your iPhone over cable | Free |
| Hosted dev | One Supabase free project (it pauses after 7 days without activity; resume it from the dashboard) | Free |
| Device | Free Apple personal team: apps signed for 7 days, no Sign in with Apple, no TestFlight | Free; $99/yr unlocks TestFlight and Sign in with Apple |
| AI | Gemini free tier (rate-limited) by default; paid providers by config | Free in development |
