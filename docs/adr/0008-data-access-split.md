# ADR-0008: Clients read and write simple data directly under RLS; workflows go through the API

- Status: Superseded by [ADR-0017](0017-business-rules-in-postgres.md)
- Date: 2026-12-12

## Context

Wrapping every CRUD call in an API endpoint doubles the code. Putting complex logic in the clients duplicates it across iOS and Android.

## Decision

- Direct via `supabase-swift`: single-table reads and simple writes fully protected by RLS (list stock, edit a profile, tick a list item).
- Postgres functions (RPC) for multi-table writes that must be atomic (`record_stock_movement`, `confirm_cook_event`).
- The `api` Edge Function for anything that calls an LLM or external service, or that orchestrates steps.
- Shared calculations (coverage, nutrition totals, unit conversion, shopping suggestions) live in SQL or the API, never only in a client.

## Consequences

- Less backend code; RLS is the main security boundary and must be tested.
- Android gets the same behaviour for free.

## Alternatives considered

- Everything through the API: more code, no added safety because RLS is already enforced.
- Logic in the clients: duplicated in two languages.
