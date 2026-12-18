# F05: Weekly meal-prep calendar

- Status: Draft
- Milestone: M1 (calendar and planned meals cooked fresh from recipes), M2 (batch portions on planned meals, with F06), M9 (AI plan generation)
- Depends on: F01, F04 (manual recipes)

## Problem
This is the core of MealNation. Deciding every day what to cook and eat takes time and leads to takeaways and waste. People who meal prep plan the week ahead: when they cook, what they cook, and which portions they eat on which day. The calendar should make that plan in minutes and keep it visible all week.

## User stories
- As a user, the app opens on this week's calendar: each day shows its prep sessions (cook) and planned meals (eat) by slot.
- As a user, I add a planned meal to a day and slot by picking a recipe and portions, or by picking portions from a batch I prepped (F06, M2).
- As a user, I move a planned meal to another day or slot, or delete it.
- As a user, I see at a glance which slots of the week are still empty.
- As a user, I mark a planned meal as eaten, which uses its portions from the batch (M2).
- As a user, I move between weeks and copy last week's plan as a starting point.
- As a user, I ask the AI for a week plan (prep sessions + meals) that respects my diet, targets, cooking-time budget and, when tracked, my stock, and I edit it before accepting (M9).

## Acceptance criteria
M1 (planned meals are cooked fresh from a recipe; batches arrive with F06 in M2):

- [ ] The week view lists Monday to Sunday with fixed slots (breakfast, lunch, dinner, snack; enum `meal_slot`), with empty slots visible.
- [ ] Planned meals can be created (recipe + portions), moved and deleted.
- [ ] Marking a planned meal as eaten sets `eaten_at`.
- [ ] Copying a week duplicates its planned meals into the target week, not marked eaten (SQL test).
- [ ] The current week is cached for offline reading (ADR-0013).
- [ ] RLS: members see and change only their household's plan (SQL test with two users).

M2 (with F06):

- [ ] The week view shows prep sessions on their days.
- [ ] A planned meal has either a `batch_id` or a `recipe_id` (database check constraint, SQL test).
- [ ] Assigning portions from a batch fails if it would exceed the batch's portions left (SQL test).
- [ ] Marking a planned meal as eaten drops the batch's portions left accordingly (SQL test).
- [ ] Copying a week also duplicates its prep sessions, without batch links (batches belong to the original cook).

M9:

- [ ] AI plan (M9) respects diet exclusions (zero violations in tests), daily time budget and targets within a tolerance, prefers stock when tracked, and is a proposal until accepted.

## Data
`planned_meals` (`household_id`, `date`, `slot meal_slot`, `portions`, `recipe_id?`, `batch_id?` (M2), `eaten_at?`); enum `meal_slot`. Batches and prep sessions are in F06.

## API
M1: direct CRUD on `planned_meals` under RLS; RPC `copy_week(household_id, from_week, to_week)`. M2: taking portions from a batch depends on its portions left, so it goes through a Postgres function that refuses with `not_enough_portions`, and direct writes to the columns it controls are revoked (ADR-0017). M9: `POST /api/plans/generate` → proposal; a Postgres function saves the confirmed plan.

## AI usage
`meal-plan` (M9). Input: diet profile, targets, recipe candidates, stock summary when tracked; output: prep sessions and planned meals with reasons.

## Out of scope
Coverage and "What can I make?" (F11); restaurant/eating-out tracking.

## Open questions
- Slots: fixed (breakfast, lunch, dinner, snack) or user-defined? Proposal: fixed for now.
- Week starts on Monday, or by locale? Proposal: locale, Monday by default.
