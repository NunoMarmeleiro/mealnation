# F06: Prep sessions & ready portions

- Status: Draft. M2 needs its own grilling session before issues are written.
- Milestone: M2 (sessions that cover meals), M3 (ready portions), M11 (AI prep timeline)
- Depends on: F05. Recipes (F04) are optional: a dish can be just a name.

## Problem
Cooking every day takes 1–2 hours. Cooking once or twice a week covers most meals in a fraction of that, but people lose track of which meals are covered, how many portions are left and what to eat first. A prep session is cooking for later, planned because there are meals to cover.

## User stories
- As a user, I see that three dinners need cooking, create a prep session on Sunday, and choose those meals; they become covered.
- As a user, I create a session first, with dishes and portions, and then book the portions into meals.
- As a user, I make several dishes in one session, such as 3 portions of curry and 2 of chili.
- As a user, I eat from a session right after it, like any other meal it covers.
- As a user, I move or delete a session and see which meals are affected.
- As a user, I add an advance step to a dish, such as soaking cod for two days, and see in the calendar when to start it.
- As a user, I keep extra portions in the fridge or freezer and use them in a later meal (M3).
- As a user, I add leftovers from a meal I cooked, or extra food I was given, as ready portions (M3).
- As a user, I get one merged timeline for a session: what to start first, what runs in parallel, shared chopping (M11).

## Acceptance criteria
M2:

- [ ] A prep session is a calendar block with a day, a start time, a duration and one or more dishes, each with a number of portions; each dish makes one batch.
- [ ] A meal's dish can be covered by a batch of a session; it books one portion per person (SQL test).
- [ ] A session shows how many portions are booked, such as "3 of 5".
- [ ] Booking more portions than are left is refused (SQL test).
- [ ] Deleting a session never deletes meals: the dishes it covered need cooking again (SQL test).
- [ ] When a session ends after a meal it covers starts, the link stays and the dish shows "needs fixing" until either one moves (SQL test).
- [ ] Skipping or deleting a meal frees the portions it booked (SQL test).
- [ ] A session counts as cooked once its time has passed; the user acts only when it didn't happen.
- [ ] A dish, cooked for a meal or in a prep session, can have advance steps, each with a name and how long before cooking it starts; that can be days (SQL test).
- [ ] An advance step shows as a marker at the moment to act, not as a block for the whole wait; repeated actions, such as changing the water, are separate markers.
- [ ] Moving the cooking moves its advance steps (SQL test).
- [ ] Copying a week (F05) also copies its prep sessions.
- [ ] RLS: prep sessions and batches are scoped to the household (SQL test).

M3:

- [ ] Portions no meal has booked are listed as ready portions, by fridge and freezer, soonest eat-by date first.
- [ ] A ready portion can cover a meal's dish.
- [ ] Leftovers and extra food that needed no cooking can be added as a batch.
- [ ] A batch has an eat-by date from its location: 3 days in the fridge and 90 in the freezer by default, or the recipe's shelf life once it has one (F04).
- [ ] Portions to be eaten after the fridge limit are suggested for the freezer.

M11:

- [ ] The prep timeline is a proposal from `prep-session`, editable before starting.

## Data
`prep_sessions` (`household_id`, `date`, `starts_at time`, `minutes`), `batches` (`household_id`, `prep_session_id?`, `name`, `recipe_id?` (M4), `portions`; M3 adds `location stock_location` and `eat_by date?`); `meal_dishes` gets `batch_id?`. Portions left is derived in SQL. States: [meal-lifecycle.md](../domain/meal-lifecycle.md), and a file each for sessions and batches when they are built.

## API
Booking depends on the portions left, so it goes through a Postgres function that refuses with `not_enough_portions` (ADR-0017). `POST /api/prep-sessions/{id}/timeline` → proposal (M11).

## AI usage
`prep-session` (M11): input recipes with steps and equipment; output ordered steps with start offsets and parallel lanes.

## Out of scope
Timers and notifications while cooking (later idea); deducting stock (F07).

## Open questions
- For the M2 grilling: what happens to booked portions when a session's portions are lowered below them? What does the user do when a session didn't happen? How does a copied session link to the copied meals? What happens when an advance step would start in the past, and is it ever ticked off?
- Model kitchen equipment (oven count, hobs) in the profile? (M11)
- Can one dish take portions from two batches? Proposal: no, one batch per dish.
