# MealNation

Prepare meals, manage your pantry, fridge and freezer stock, track nutrition: everything needed for a smooth week, in as little time as possible.

- **Stock manager at the core**: pantry, fridge and freezer with expiry, low-stock and full history.
- **Plan from what you have**: "What can I make?", weekly plans and batch-cooking prep sessions.
- **Cook and deduct**: stock updates when you cook, and you correct what you actually used.
- **Shop only for what you choose**: suggestions from your plan minus your stock.
- **Nutrition**: kcal and protein for gym goals; micronutrient gaps for vegans and vegetarians.
- **AI for the tedious parts**: barcode, fridge-photo and receipt capture, recipe import, plan generation. You confirm every proposal.

## Stack

SwiftUI iOS app (Android in Kotlin later) · Supabase (Postgres + RLS, Auth, Storage) · one Deno Edge Function (Hono + Zod + OpenAPI) · Vercel AI SDK (Gemini / Claude / OpenAI by config). The reasons are in [docs/adr](docs/adr/README.md).

## Getting started

Prerequisites: Xcode (App Store), Docker Desktop, and `brew install xcodegen deno supabase/tap/supabase`.

```sh
# Backend
cp supabase/functions/.env.example supabase/functions/.env   # add a Gemini key (free at aistudio.google.com)
supabase start
supabase functions serve api
curl http://127.0.0.1:54321/functions/v1/api/health

# iOS
cp apps/ios/Config/Secrets.example.xcconfig apps/ios/Config/Secrets.xcconfig   # bundle prefix, team, publishable key
cd apps/ios && xcodegen generate && open MealNation.xcodeproj
```

## Working on it

Development is agent-driven. Start with [AGENTS.md](AGENTS.md) (also loaded by Claude Code through [CLAUDE.md](CLAUDE.md)), then [docs/progress.md](docs/progress.md).
