# Architecture Decision Records

Copy [0000-template.md](0000-template.md) for a new decision. Number sequentially and never reuse a number. To change a decision, write a new ADR and mark the old one `Superseded by`.

| # | Decision | Status |
|---|---|---|
| [0001](0001-record-architecture-decisions.md) | Record architecture decisions as ADRs | Accepted |
| [0002](0002-native-clients-swiftui-first.md) | Native clients: SwiftUI first, Kotlin/Compose later | Accepted |
| [0003](0003-xcodegen-and-spm-modules.md) | XcodeGen project + local Swift package | Accepted |
| [0004](0004-supabase-backend.md) | Supabase (free tier) as backend platform | Accepted |
| [0005](0005-single-edge-function-api.md) | One Edge Function `api` with Hono | Accepted |
| [0006](0006-provider-agnostic-ai.md) | Vercel AI SDK with per-task model config | Accepted |
| [0007](0007-contract-first-openapi.md) | Contract-first API: Zod → OpenAPI → clients | Accepted |
| [0008](0008-data-access-split.md) | Direct CRUD under RLS; workflows via the API | Superseded by [0017](0017-business-rules-in-postgres.md) |
| [0009](0009-stock-ledger.md) | Stock as an append-only movement ledger | Accepted |
| [0010](0010-nutrition-data-sources.md) | USDA + Open Food Facts for nutrition | Accepted |
| [0011](0011-stock-capture-review.md) | Barcode + LLM vision capture, always user-confirmed | Accepted |
| [0012](0012-recipe-import-jsonld-first.md) | Recipe import: JSON-LD first, LLM fallback | Accepted |
| [0013](0013-online-first-offline-cache.md) | Online-first with week plan, stock and shopping cache | Accepted |
| [0015](0015-meal-prep-core-batches.md) | Meal-prep calendar at the core; prepared portions as batches | Superseded by [0021](0021-meals-first-cooking-covers-them.md) |
| [0014](0014-auth-email-otp.md) | Email OTP now, Sign in with Apple later | Accepted |
| [0016](0016-soft-delete-with-grace-period.md) | Soft delete with a 30-day grace period and per-user restore | Accepted |
| [0017](0017-business-rules-in-postgres.md) | Business rules in Postgres; the API for AI and external services | Accepted |
| [0018](0018-ios-feature-modules.md) | iOS feature modules with ViewModels and repository protocols | Accepted |
| [0019](0019-schema-files.md) | Schema files describe the database; migrations are generated | Accepted |
| [0020](0020-boundaries-own-their-domain.md) | Each iOS feature owns its domain types | Accepted |
| [0021](0021-meals-first-cooking-covers-them.md) | Meals first; cooking covers them | Accepted |
