# F10: Households & sharing

- Status: Draft
- Milestone: M10
- Depends on: F02, F08

## Problem
Couples and families share a fridge and a shopping list. Stock is only accurate if everyone in the household updates the same data.

## User stories
- As a user, I invite someone to my household with a code or link.
- As a member, I see and update the same week plan, prep sessions, recipes, stock and shopping list.
- As a member, I see live updates to the shopping list while someone else is in the store.
- As a member, I keep my own diet profile, targets and intake log.

## Acceptance criteria
- [ ] Invite codes expire after 7 days and can be revoked.
- [ ] RLS tests prove members share household data and non-members see nothing.
- [ ] Shopping list updates arrive via Supabase Realtime within ~2 s.
- [ ] Plan generation considers all members' diet exclusions for shared meals.
- [ ] Intake logs and targets stay private to each person.

## Data
`household_members` (role: owner|member), `household_invites`.

## API
Postgres functions to create and revoke an invite (ADR-0017; named when built); RPC `accept_invite(code)`.

## AI usage
None.

## Out of scope
Multiple households per user in the UI (the data model allows it).

## Open questions
- Per-member portions in shared meals (e.g. gym-goer eats 1.5 portions)?
- When an author leaves a shared household, what happens to the remaining members' access to their recipes already in the week plan (keep access, lose it, or copy)?
- Admins: a role between owner and member for managing members; ownership passes to the first admin added when the owner leaves ([user-lifecycle](../domain/user-lifecycle.md)).
