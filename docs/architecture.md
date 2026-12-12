# Architecture

How MealNation is built and why. Decisions are recorded in [adr/](adr/README.md); this document is the current picture. When they disagree, the newest accepted ADR wins, and this document gets fixed.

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
| iOS app | Swift 6, SwiftUI, `@Observable`, iOS 18+ | Screens, camera and barcode capture, review screens for AI proposals, offline cache |
| `MealNationKit` | Local Swift package | All app code except the app shell: `Domain` now, and later one module per feature plus `APIClient` |
| Postgres | Supabase | Source of truth; RLS isolates households; SQL functions for stock maths |
| Edge Function `api` | Deno + Hono + `@hono/zod-openapi` | AI workflows, external data lookups, multi-step operations, contract owner |
| Android app (M10) | Kotlin + Jetpack Compose | Same API contract and same Supabase tables |

## Request paths

Two paths, chosen by what the operation does ([ADR-0008](adr/0008-data-access-split.md)):

1. **Direct (supabase-swift → Postgres)**: single-table reads and writes that RLS fully protects, such as listing stock, editing a diet profile or ticking a shopping item. Writes that must stay consistent across tables go through a Postgres function called by RPC (for example `record_stock_movement`).
2. **API (`/functions/v1/api/*`)**: anything that calls an LLM or an external service, or that orchestrates several steps: scanning a photo, importing a recipe, generating a plan, cooking with deductions.

Every API route except `/api/health` and `/api/openapi.json` sits behind the Supabase auth middleware, so `c.var.supabase` is the caller-scoped client and RLS still applies. Use the Hono bridge from the [@supabase/server framework guide](https://supabase.com/docs/reference/server/frameworks#hono) (`toHono([withRequiredClaims(), withSupabaseClient()])`) and add it with the first user route (M1). The admin client is only for work that truly needs to bypass RLS, with a comment saying why.

## Contract

`supabase/functions/api/app.ts` defines routes with Zod schemas → `deno task openapi` writes `contracts/openapi.json` → the iOS `APIClient` module generates its client with Apple's `swift-openapi-generator` (set up in M1) → Android generates from the same file. CI fails if the committed contract is stale ([ADR-0007](adr/0007-contract-first-openapi.md)).

## Glossary and data model

These terms are the shared language for code, specs and prompts. Use them exactly.

| Term | Meaning |
|---|---|
| **Household** | The unit of sharing. Stock, recipes, plans and lists belong to a household; a user can belong to several (M9). Solo users get a household of one on sign-up. |
| **Profile** | A user's settings within the app: name, diet profile, nutrition targets. |
| **Diet profile** | `diet_type` (omnivore, pescatarian, vegetarian, vegan), allergies, excluded foods, daily cooking-time budget. Applies to plan generation and recipe filtering. |
| **Nutrition target** | Daily goals: kcal, protein, carbs, fat, fibre, and watched micronutrients (B12, iron, zinc, calcium, iodine, omega-3, vitamin D). Presets for gym goals and vegan completeness. |
| **Food** | A generic ingredient (chickpeas, rice), from USDA or created by the user. Has nutrients per 100 g and a default unit. |
| **Product** | A branded, barcoded item (from Open Food Facts) linked to a Food. Has a pack size. |
| **Stock item** | What the household has of one Food/Product in one **location** (pantry, fridge, freezer), with quantity, expiry date, opened date and an optional low-stock threshold. |
| **Stock movement** | One append-only change to a stock item, with a reason: `purchase`, `cook`, `adjust`, `waste`, `scan`, `move`. Quantity = sum of movements. |
| **Recipe** | Ingredients (Food + quantity + unit), steps, servings, active and total time, source URL, and computed nutrition per serving. |
| **Coverage** | For a recipe and the current stock: how much of each ingredient is in stock. Classes: *cookable now*, *missing a few*, *needs shopping*. |
| **Meal plan / planned meal** | A week of planned meals (date, slot, recipe, servings). Each shows its coverage. |
| **Prep session** | A batch-cooking block that cooks several planned meals together, with a merged step timeline and portions for fridge and freezer. |
| **Cook event** | The user marks a recipe or prep session as cooked. The server proposes deductions (recipe × servings); the user edits actual amounts, swaps or extras, then confirms, which writes `cook` movements. Cooked portions can go into stock as a prepared meal. |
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
  households ||--o{ stock_items : owns
  foods ||--o{ stock_items : "is of"
  stock_items ||--o{ stock_movements : "changed by"
  households ||--o{ recipes : owns
  recipes ||--o{ recipe_ingredients : lists
  foods ||--o{ recipe_ingredients : uses
  households ||--o{ planned_meals : plans
  recipes ||--o{ planned_meals : "planned as"
  prep_sessions ||--o{ planned_meals : batches
  households ||--o{ cook_events : records
  cook_events ||--o{ stock_movements : writes
  households ||--o{ shopping_list_items : lists
  profiles ||--o{ intake_logs : logs
```

Conventions:

- Every household-owned table has `household_id` and an RLS policy `household_id in (select household_ids_for(auth.uid()))`.
- Quantities are `numeric` in canonical units (`measure_unit` enum: `g`, `ml`, `unit`). Nutrients are stored per 100 g (or 100 ml) in a `jsonb` keyed by nutrient code, plus real columns for kcal and macros for fast sums.
- `stock_items.quantity` is maintained by a trigger on `stock_movements` insert ([ADR-0009](adr/0009-stock-ledger.md)). Clients insert movements through `record_stock_movement(...)`; they never update quantity directly.
- Enums shared with clients (`stock_location`, `measure_unit`, `diet_type`) must match `MealNationKit/Domain` raw values (`DatabaseEnumContractTests` guards the Swift side).
- Timestamps are `timestamptz`; dates the user thinks of as days (expiry, plan date) are `date`.

## AI pipeline

All AI runs in the Edge Function through the Vercel AI SDK ([ADR-0006](adr/0006-provider-agnostic-ai.md)).

1. A route receives input (image path in Storage, URL, plan request).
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

Online-first. The app caches the stock list and the active shopping list in SwiftData and queues shopping check-offs made offline, replaying them on reconnect ([ADR-0013](adr/0013-online-first-offline-cache.md)). Full offline sync is out of scope until it is needed.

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
