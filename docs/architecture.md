# Architecture

How MealNation is built and why. Decisions are recorded in [adr/](adr/README.md); this document is the current picture. When they disagree, the newest accepted ADR wins, and this document gets fixed.

## Product priorities

1. **Meal-prep calendar** (the core): a week of prep sessions (cook events) and planned meals (eat events), fed by recipes. Cook once, eat several times.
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

## Glossary and data model

These terms are the shared language for code, specs and prompts. Use them exactly.

| Term | Meaning |
|---|---|
| **Household** | The unit of sharing. Plans, recipes, stock and lists belong to a household; a user can belong to several (M9). Solo users get a household of one on sign-up. |
| **Profile** | A user's settings within the app: name, diet profile, nutrition targets. |
| **Diet profile** | `diet_type` (omnivore, pescatarian, vegetarian, vegan), allergies, excluded foods, daily cooking-time budget, prep sessions per week. Applies to plan generation and recipe filtering. |
| **Nutrition target** | Daily goals: kcal, protein, carbs, fat, fibre, and watched micronutrients (B12, iron, zinc, calcium, iodine, omega-3, vitamin D). Presets for gym goals and vegan completeness. |
| **Food** | A generic ingredient (chickpeas, rice), from USDA or created by the user. Has nutrients per 100 g and a default unit. The shared root of recipes and stock. |
| **Product** | A branded, barcoded item (from Open Food Facts) linked to a Food. Has a pack size. |
| **Recipe** | Ingredients (Food + quantity + unit), steps, servings, active and total time, source URL, and computed nutrition per serving. |
| **Week plan** | The calendar for one week (Monday to Sunday) and the app's home screen. It shows two kinds of events: prep sessions and planned meals. |
| **Prep session** | A cook event on the calendar: date, start time and target duration. It cooks one or more recipes, each producing a batch, with a merged step timeline. |
| **Batch** | The portions of one recipe cooked in a prep session (or left over from a fresh cook), with a location (fridge or freezer, `stock_location`) and an eat-by date. Portions left = portions cooked − portions eaten. A batch is not a stock item. |
| **Planned meal** | An eat event on the calendar: date, slot, servings. It takes its portions from a batch (`batch_id`), or is cooked fresh from a recipe (`recipe_id`) in that slot. Each shows its coverage when stock is tracked. |
| **Stock item** | What the household has of one Food/Product in one **location** (pantry, fridge, freezer), with quantity, expiry date, opened date and an optional low-stock threshold. |
| **Stock movement** | One append-only change to a stock item, with a reason: `purchase`, `cook`, `adjust`, `waste`, `scan`, `move`. Quantity = sum of movements. |
| **Coverage** | For a recipe and the current stock: how much of each ingredient is in stock. Classes: *cookable now*, *missing a few*, *needs shopping*. |
| **Cook event** | The user marks a prep session or a fresh-cooked planned meal as cooked. Its batches become available for eating. When stock is tracked, the server proposes deductions (recipe × servings); the user edits actual amounts, swaps or extras, then confirms, which writes `cook` movements. |
| **Shopping list** | Items the user chose to buy. Suggestions = plan needs − stock (rounded to pack size) + staples below threshold. Checking an item off writes a `purchase` movement. |
| **Intake log** | What a person ate (portions of cooked meals or single foods), with nutrients taken from the amounts actually used. |
| **Proposal** | Any AI output (scanned items, extracted recipe, plan). Always shown on a review screen; nothing is written until the user confirms. |

### Tables (target schema, built from M1 on)

```mermaid
erDiagram
  households ||--o{ household_members : has
  profiles ||--o{ household_members : joins
  profiles ||--|| diet_profiles : has
  profiles ||--|| nutrition_targets : has
  foods ||--o{ products : "branded as"
  households ||--o{ recipes : owns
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

- Every household-owned table has `household_id` and an RLS policy `household_id in (select household_ids_for(auth.uid()))`.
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
