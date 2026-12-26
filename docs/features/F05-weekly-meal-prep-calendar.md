# F05: Meal calendar

- Status: Ready for M1, Draft for M11
- Milestone: M1 (calendar), M11 (AI plan generation)
- Depends on: nothing beyond sign-in and a household

## Problem
This is the core of MealNation. Deciding every day what to cook and eat takes time and leads to takeaways and waste. The calendar treats meals like meetings: blocks of time you create, move and delete, so the week's eating and cooking are decided once and visible all week. It must be useful with nothing but typed names ([ADR-0021](../adr/0021-meals-first-cooking-covers-them.md)).

M1 is a paper diary: write a meal down, move it, cross it out. If a paper diary couldn't do it, question whether it belongs in M1.

## User stories
- As a user, the app opens on my calendar, and I add a meal by typing a name and choosing a day and time.
- As a user, I see which meals still need cooking.
- As a user, I cook a dish right before its meal and see cooking and eating as one block in two colours.
- As a user, I say what stays fixed: when I start, when I eat or when I finish.
- As a user, I combine dishes in one meal, including food I don't cook (takeaway, food someone else made, a can of chickpeas).
- As a user, I move, edit, skip or delete a meal.
- As a user, I look at a whole week and copy last week's plan as a starting point.
- As a user, I ask the AI for a week plan that respects my diet, targets, cooking-time budget and, when tracked, my stock, and I edit it before accepting (M11).

## Examples

| Situation | In the calendar |
|---|---|
| Fixed point "start at 13:00", cook 30 min, eat 30 min | Cooking 13:00–13:30, eating 13:30–14:00 |
| Fixed point "eat at 14:00", cook 30 min | Cooking 13:30–14:00, eating from 14:00 |
| The same meal, with cooking moved earlier | Cooking 13:00–13:30, a gap, eating from 14:00 |
| "Start at 13:00" with nothing to cook | Eating from 13:00 |
| Fried tofu and peas, with rice someone else made | One meal, two dishes: one cooked for the meal, one with no cooking |
| Takeaway | One meal with one dish that needs no cooking |

## Acceptance criteria
M1:

- [ ] A prototype decides the layout, starting from the style of Apple's Calendar: several days on an hour grid and a whole-week view (#52).
- [ ] A meal can be created from a name, a day and a time; eating lasts 30 minutes by default (#11).
- [ ] A meal always has at least one named dish, saved with it in one transaction (SQL test, #11).
- [ ] Meals may overlap and may be added in the past (#11).
- [ ] RLS: members see and change only their household's meals (SQL test with two users, #11).
- [ ] A dish without a source shows as "needs cooking" (#53).
- [ ] A meal has cooking exactly when one of its dishes is cooked for it; cooking is on the same day and ends no later than eating starts (SQL test, #53).
- [ ] The fixed point stays in place when a duration changes or the cooking is removed (#53).
- [ ] A meal can have several dishes, each with its own source; "no cooking" takes an optional note (#54).
- [ ] A meal has a number of people (1 by default) and an optional meal type that never restricts its time (#54).
- [ ] Meals can be edited, moved with their cooking, soft-deleted and skipped (#12).
- [ ] A meal counts as eaten once its time has passed, unless skipped; the user confirms nothing (#12).
- [ ] Copying a week duplicates its meals and dishes into the target week, not marked skipped (SQL test, #13).
- [ ] Copying a week always asks for confirmation. When the target week already has meals, the user chooses: add the copies beside them, replace them, or cancel. Replaced meals are soft-deleted, and a retry never copies twice (SQL test, #13).
- [ ] The current week is cached for offline reading (ADR-0013, #14).

M11:

- [ ] The AI plan respects diet exclusions (zero violations in tests), daily time budget and targets within a tolerance, prefers stock when tracked, and is a proposal until accepted.

## Data
- `meals`: `household_id`, `date`, `eats_at time`, `eat_minutes` (default 30), `cooks_at time?`, `cook_minutes?`, `fixed_point` (`start`, `eat`, `finish`), `people` (default 1), `meal_type?`, `skipped_at?`, deletion marker (ADR-0016).
- `meal_dishes`: `household_id`, `meal_id`, `position`, `name`, `source dish_source?` (null means needs cooking), `note?`. M2 adds the link to a batch, M4 the link to a recipe.
- Enums `fixed_point`, `meal_type` (`breakfast`, `lunch`, `dinner`, `snack`) and `dish_source` (`cooked`, `no_cooking`; M2 and M3 add theirs).
- Day and time are wall-clock values, not `timestamptz`: a meal at 14:00 stays at 14:00 when the phone changes time zone.
- States: [meal-lifecycle.md](../domain/meal-lifecycle.md).

## API
Reads are direct, under RLS. A meal and its dishes are written by RPC `save_meal(payload)`, so they always agree; RPC `copy_week(household_id, from_week, to_week)`. M11: `POST /api/plans/generate` → proposal; a Postgres function saves the confirmed plan.

## AI usage
`week-plan` (M11). Input: diet profile, targets, recipe candidates, stock summary when tracked; output: prep sessions and meals with reasons.

## Out of scope
Prep sessions, batches and advance steps such as soaking (F06; in M1 the user makes the cooking longer); recipes behind a dish (F04); coverage (F11). Later ideas, with no milestone: undoing the last change (such as a copied week), repeating meals, sync with Apple or Google Calendar, a "planned vs happened" report, the user's own tags.

## Open questions
- Week starts on Monday, or by locale? Proposal: locale, Monday by default.
