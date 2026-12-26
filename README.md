# MealNation

Plan your meals like meetings: put them on a calendar, see which ones need cooking, and cook ahead for them. Later, keep the pantry, fridge and freezer in step with the plan, and track nutrition.

- **Meal calendar at the core**: a meal is a block with a name and a time; no recipe needed. Cook it right before eating, or cover several meals with one prep session.
- **Ready portions**: extras and leftovers wait in the fridge or freezer for a later meal.
- **Stock manager**: pantry, fridge and freezer with expiry, low-stock and full history, so the plan knows which ingredients you have.
- **Plan from what you have**: "What can I make?" and per-meal coverage once stock is tracked.
- **Cook and deduct**: finishing a prep session updates stock, and you correct what you actually used.
- **Shop only for what you choose**: suggestions from your plan minus your stock.
- **Nutrition**: kcal and protein for gym goals; micronutrient gaps for vegans and vegetarians.
- **AI for the tedious parts**: barcode, fridge-photo and receipt capture, recipe import, plan and prep-timeline generation. You confirm every proposal.

## Stack

SwiftUI iOS app (Android in Kotlin later) · Supabase (Postgres + RLS, Auth, Storage) · one Deno Edge Function (Hono + Zod + OpenAPI) · Vercel AI SDK (Gemini / Claude / OpenAI by config). The reasons are in [docs/adr](docs/adr/README.md).

## Getting started

Prerequisites: Xcode (App Store), Docker Desktop, and `brew install xcodegen deno supabase/tap/supabase`.

```sh
# Backend
cp supabase/functions/.env.example supabase/functions/.env   # add a Gemini key (free at aistudio.google.com)
scripts/local_backend.sh   # keeps running; use another terminal for the rest
curl http://127.0.0.1:54321/functions/v1/api/health

# iOS
cp apps/ios/Config/Secrets.example.xcconfig apps/ios/Config/Secrets.xcconfig   # bundle prefix, team, publishable key
cd apps/ios && xcodegen generate && open MealNation.xcodeproj
```

## Working on it

Development is agent-driven. Start with [AGENTS.md](AGENTS.md) (also loaded by Claude Code through [CLAUDE.md](CLAUDE.md)), then [docs/progress.md](docs/progress.md).
