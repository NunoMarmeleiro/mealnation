# ADR-0016: Soft-delete what users delete, restorable for a 30-day grace period

- Status: Accepted
- Date: 2026-12-15

## Context

Users delete things by mistake: a recipe, a planned meal, their whole account. A hard delete loses the work for good. App Store guideline 5.1.1(v) also requires in-app account deletion before release, and a deleted user's shared household must keep working.

## Decision

- Every delete a user makes is a soft delete: the row is marked deleted and disappears from the app, but stays restorable for a **grace period** of 30 days (one constant for every entity for now). A daily `pg_cron` job hard-deletes what is past the grace period.
- **Recently deleted** lists what one user deleted. Only that user can restore it, from there.
- One deletion carries its dependents: deleting something also soft-deletes what cannot exist without it, as one deletion. Restoring brings the whole deletion back; a dependent cannot be restored while its parent is deleted. Which dependents count is decided per entity in `docs/domain/<entity>-lifecycle.md`.
- Exceptions, hard-deleted or never deleted: stock movements (append-only ledger, ADR-0009; a correction is a new movement), shopping list items (throwaway lines), proposals (never real data until confirmed).
- User deletion uses our own marker on the profile, not Supabase Auth's built-in soft delete, which obfuscates the identity so the user can never sign in again. The rules are in [user-lifecycle.md](../domain/user-lifecycle.md).
- Adopted step by step: each entity gets its soft-delete marker in the issue that first adds a delete action for it, together with RLS and queries that hide deleted rows.

## Consequences

- Every soft-deletable table carries a deletion marker; RLS policies, views and unique constraints must ignore deleted rows. Forgetting the filter shows deleted data, so pgTAP tests for each entity's delete must prove deleted rows are hidden.
- The purge job is the only hard delete; cascades and foreign keys are designed for it.
- Users can undo their own mistakes without support. Members cannot undo each other's deletions.

## Alternatives considered

- Hard delete everywhere: simplest, but mistakes are permanent.
- Internal-only soft delete (no Recently deleted): safety without the UI, but users could not restore anything themselves.
- Any member restores anything in the household: users do not expect to undo someone else's action.
- Supabase Auth soft delete for users: the user can no longer sign in, so restore by signing in is impossible.
