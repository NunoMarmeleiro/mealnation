# F05: "What can I make?" & meal plan

- Status: Draft
- Milestone: M4 (coverage), M5 (manual plan), M8 (AI plan)
- Depends on: F02, F04

## Problem
Deciding what to eat takes time, and planning without looking at stock leads to waste and extra shopping. Users should plan from what they have and buy only when they decide to.

## User stories
- As a user, I open "What can I make?" and see recipes ranked: cookable now, missing 1–2 items, needs shopping.
- As a user, recipes that use items expiring soon rank higher.
- As a user, I drag recipes into a week plan (date, slot, servings) and each shows its coverage.
- As a user, for a meal that is not fully covered, I choose: buy the missing items, substitute, or swap the meal.
- As a user, I ask the AI for a week plan that respects my diet, nutrition targets, cooking-time budget and stock, and I edit it before accepting.

## Acceptance criteria
- [ ] Coverage is computed in SQL for (recipe, household, servings), accounting for stock already reserved by earlier planned meals in the same week.
- [ ] Ranking: coverage class, then expiring-soon usage, then user rating.
- [ ] Missing ingredients list shows quantity needed vs. in stock.
- [ ] Planned meals can be created, moved and deleted; each shows live coverage.
- [ ] AI plan respects diet exclusions (zero violations in tests), daily time budget and targets within a tolerance, and prefers stock; it is a proposal until accepted.

## Data
`planned_meals` (`household_id`, `date`, `slot`, `recipe_id`, `servings`, `prep_session_id?`); SQL function `recipe_coverage(...)`.

## API
RPC `what_can_i_make(household_id, servings)`; direct CRUD on `planned_meals`; `POST /api/plans/generate` (M8).

## AI usage
`meal-plan` (M8). Input: diet profile, targets, stock summary, recipe candidates; output: planned meals with reasons.

## Out of scope
Restaurant/eating-out tracking.

## Open questions
- Slots: fixed (breakfast, lunch, dinner, snack) or user-defined? Proposal: fixed for now.
