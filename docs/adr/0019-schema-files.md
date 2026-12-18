# ADR-0019: Describe the database in schema files and generate migrations from them

- Status: Accepted
- Date: 2026-12-18

## Context

Business rules live in Postgres ([ADR-0017](0017-business-rules-in-postgres.md)), so functions and policies will change often. With handwritten migrations, today's version of a rule is spread over every migration that touched it, and changing a function means repeating its whole body in a new file. A trial on the existing database (#27) showed that the Supabase CLI's `pg-delta` engine keeps every permission: policies, column grants, revokes and definer rights.

## Decision

- `supabase/schemas/` describes the database as it should be now, with a folder per boundary. It is the only place to edit the schema.
- `supabase db schema declarative sync --no-apply --name <name>` compares it with the migrations and writes the next migration. Migrations stay committed and reviewed: they are what runs on a database.
- A migration is handwritten only for what a schema file cannot express: changing data, and renames, which a comparison may see as a drop and a create. A rename is made in the schema files as well.
- An applied migration is never edited.

## Consequences

- A rule's current version is in one file, and its pull request shows the lines that changed.
- `scripts/check.sh db` fails when the schema files and the migrations disagree.
- Generated migrations are longer than handwritten ones, because they spell out default grants. Read each one, above all for `drop` and `revoke`.
- Changes made in Studio or `psql` are not picked up.
- There is no automatic rollback, as with handwritten migrations. To undo a released change, revert the schema files and generate a new migration. That restores structure, not deleted data; only a backup does, and the free plan has none, so run `supabase db dump` before a destructive release.
- Once the app has users, older app versions keep calling the database after a release. Add first, and remove only when no supported version uses the old shape.

## Alternatives considered

- Handwritten migrations: easier to review one by one, but nowhere shows the current rules.
- The per-object tree that `supabase db schema declarative generate` writes: split by object type, not by boundary, and it drops our SQL comments outside function bodies.
