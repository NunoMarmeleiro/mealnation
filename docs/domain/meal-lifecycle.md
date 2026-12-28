# Meal lifecycle

How a meal and its dishes change state ([ADR-0021](../adr/0021-meals-first-cooking-covers-them.md)). Built so far: `save_meal` creates a meal with its dishes or replaces it, which can change its day and time. Skipping and deleting arrive with #12, sources with #53 and #54, prep sessions with M2 and ready portions with M3. Terms: [GLOSSARY.md](../../GLOSSARY.md).

## Meal

| State | Meaning |
|---|---|
| Upcoming | Its time has not passed. |
| Eaten | Its time has passed and it was not skipped. Worked out from the time; nobody confirms it. |
| Skipped | The user said it didn't happen. |
| Deleted | Soft-deleted with its dishes, restorable within the grace period ([ADR-0016](../adr/0016-soft-delete-with-grace-period.md)). |

| From → To | Trigger | What happens |
|---|---|---|
| Upcoming → Eaten | Time passes | Nothing is written. |
| Upcoming or Eaten → Skipped | The user marks it skipped | Portions it booked from a batch become ready portions again (M2, M3). |
| Skipped → Upcoming or Eaten | The user undoes the skip | It books its portions again, if they are still free (M2, M3). |
| Upcoming or Eaten → Upcoming or Eaten | The user moves it | Its cooking moves with it. |
| Any → Deleted | The user deletes it | Its dishes go with it, and the portions it booked become ready portions (M2, M3). |

## Dish

| State | Meaning |
|---|---|
| Needs cooking | It has no source. Every new dish starts here. |
| Covered | It has a source: cooked for the meal, prep session, ready portion or no cooking. |
| Needs fixing | Its source is a prep session that ends after the meal starts. Worked out from the times. |

| From → To | Trigger | What happens |
|---|---|---|
| Needs cooking → Covered | The user chooses a source | Choosing "cooked for the meal" adds cooking to the meal. |
| Covered → Needs cooking | The user removes the source, or its prep session is deleted | When no dish is cooked for the meal any more, its cooking goes. |
| Covered → Needs fixing | The prep session or the meal moves so the session ends too late | The link stays. |
| Needs fixing → Covered | Either one moves so the times work again | Nothing else changes. |
