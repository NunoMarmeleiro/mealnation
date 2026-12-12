# ADR-0004: Use Supabase (free tier) as the backend platform

- Status: Accepted
- Date: 2026-12-12

## Context

Development is unfunded, so the backend must be free. The data is relational (foods, recipes, stock, plans, nutrients), needs auth, photo storage, per-household isolation and, later, realtime shared lists.

## Decision

Use Supabase: Postgres with Row Level Security, Auth, Storage, Edge Functions and Realtime. Local development runs the full stack with `supabase start` (Docker). Schema changes are SQL migrations in `supabase/migrations/`.

## Consequences

- One free service covers database, auth, storage and server code.
- RLS policies become part of every schema change.
- A free project pauses after 7 days without activity; resume it from the dashboard.
- Moving off Supabase later is feasible because it is standard Postgres.

## Alternatives considered

- Firebase: free tier, but a document store fits nutrition and inventory joins poorly.
- Custom API + managed Postgres: more control, more ops and a monthly cost.
