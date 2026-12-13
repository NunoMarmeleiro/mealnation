# F11: "What can I make?" & coverage

- Status: Draft
- Milestone: M5
- Depends on: F02, F04, F05

## Problem
Once stock is tracked, the plan should be honest about ingredients: which meals can be cooked with what is at home, and what is missing. Planning without looking at stock leads to waste and extra shopping.

## User stories
- As a user, I open "What can I make?" and see recipes ranked: cookable now, missing 1–2 items, needs shopping.
- As a user, recipes that use items expiring soon rank higher.
- As a user, each prep session and fresh-cooked planned meal in my week shows its coverage.
- As a user, for a meal that is not fully covered, I choose: buy the missing items (F08), substitute, or swap the meal.

## Acceptance criteria
- [ ] Coverage is computed in SQL for (recipe, household, servings), accounting for stock already reserved by earlier prep sessions and planned meals in the same week.
- [ ] Ranking: coverage class, then expiring-soon usage, then user rating.
- [ ] Missing ingredients list shows quantity needed vs. in stock.
- [ ] Calendar events show live coverage only when the household tracks stock; without stock the calendar is unchanged (F05).

## Data
SQL function `recipe_coverage(...)`; reads `stock_items`, `recipe_ingredients`, `prep_sessions`, `batches`, `planned_meals`.

## API
RPC `what_can_i_make(household_id, servings)`; RPC `week_coverage(household_id, week_start)`.

## AI usage
None.

## Out of scope
Automatic substitutions (suggested by hand in F07).

## Open questions
- Should coverage reserve specific stock items, or only quantities? (shared with F07)
