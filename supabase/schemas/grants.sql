-- Supabase grants every new table in `public` to both client roles. Take that back, so each table's
-- schema file states what signed-in users may do and `anon` gets nothing (ADR-0017).
alter default privileges for role postgres in schema public revoke all on tables from anon, authenticated;
