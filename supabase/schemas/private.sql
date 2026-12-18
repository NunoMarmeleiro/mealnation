-- Helpers for policies live in `private`, which the Data API does not expose, so nobody can call
-- household_ids_for() with another user's id over RPC.
create schema private;

grant usage on schema private to authenticated;
