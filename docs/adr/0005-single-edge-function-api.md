# ADR-0005: Run server logic in one Edge Function named `api`, routed with Hono

- Status: Accepted; partly replaced by [ADR-0017](0017-business-rules-in-postgres.md)
- Date: 2026-12-12

## Context

AI keys must never ship in the app, and logic must be shared by iOS and Android. Supabase Edge Functions (Deno, TypeScript) are free and next to the database. Many small functions mean many cold starts, duplicated setup and duplicated deploys.

## Decision

- One function, `supabase/functions/api`, serves every route under `/api/*`, routed by Hono through `@hono/zod-openapi`.
- Code inside it is organised by feature folders (`plans/`, `recipes/`, `stock/`, `ai/`, ...), each with `*_test.ts` files run by `deno test`.
- Auth: `verify_jwt` is off for the function; routes are gated in code with the `@supabase/server` Hono bridge (see architecture.md). Only `/api/health` and `/api/openapi.json` are public.
- Dependencies use `npm:`/`jsr:` specifiers in `deno.json`, with major-version ranges. Deno's 24-hour minimum dependency age stays on.

## Consequences

- One deploy (`supabase functions deploy api`), one cold start, shared middleware.
- Long AI calls must fit within the Edge Function wall-clock limit; anything longer becomes a background job (`EdgeRuntime.waitUntil`) that the client polls.

## Alternatives considered

- One function per endpoint: duplicated setup and cold starts.
- Separate Node service (Fly, Render, Railway): free tiers are unreliable or sleep, and it is another platform.
