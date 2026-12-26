# F04: Recipes

- Status: Draft
- Milestone: M4 (foods catalogue, manual create and edit), M5 (import), M11 (generate and discover)
- Depends on: F05 (dishes to attach recipes to)

## Problem
Users find recipes everywhere and lose them. In the calendar a dish is only a name; a recipe says how to make it. Recipes must be in a structured form (foods + quantities, portions, fridge and freezer shelf life) for coverage, deductions, shopping and nutrition to work.

## User stories
- As a user, I attach a recipe to a dish in my calendar, or turn a dish I typed into a recipe.
- As a user, I create a recipe by hand: ingredients from the foods list, portions, steps, times, and how long it keeps in the fridge and freezer.
- As a user, I save advance steps such as soaking in a recipe, and a dish that uses it gets them.
- As a user, I share a recipe page from Safari or another app to MealNation and it is imported.
- As a user, I paste a URL to import.
- As a user, I edit an imported recipe (ingredients, portions, steps, times).
- As a user, I ask for a recipe that uses what I have and fits my diet and time.
- As a user, I filter my recipes by diet, time, protein per portion, and (once stock is tracked) coverage.

## Acceptance criteria
- [ ] A dish can point to a recipe, and keeps working without one.
- [ ] Recipes can be created and edited by hand in M4, with ingredients picked from `foods` in canonical units.
- [ ] A recipe stores optional fridge and freezer shelf life in days, used for batch eat-by dates (F06).
- [ ] Import uses JSON-LD when present (no LLM call) and falls back to `recipe-extract` otherwise (ADR-0012).
- [ ] Each ingredient is normalised to quantity + canonical unit + matched food; unmatched ones are flagged in the review.
- [ ] The imported recipe is a proposal; saving requires confirmation.
- [ ] Nutrition per portion is computed in SQL from ingredients.
- [ ] Recipes conflicting with the diet profile are labelled (and hidden from plan generation).
- [ ] Share Extension target exists in `project.yml` and hands the URL to the app.

## Data
`foods` (seeded, read-only to users), `recipes`, `recipe_ingredients`, `recipe_steps`; `recipe_id?` on `meal_dishes` and `batches`; view `recipe_nutrition`.

## API
RPC `save_recipe(payload)` saves the recipe, its ingredients and its steps atomically, for manual recipes and confirmed proposals alike (ADR-0017). `POST /api/recipes/import` → proposal; `POST /api/recipes/generate` → proposal (M11).

## AI usage
`recipe-extract` (fallback import), `recipe-generate` (M11).

## Out of scope
Public recipe sharing between households; video recipe import.

## Ownership
A recipe has an author (the user who wrote or imported it) and is seen by the members of the author's households. Only the author edits or deletes it; other members plan and cook with it. It survives the author's deletion, shown as by a deleted user. Publishing recipes beyond the household is a possible future social feature.

## Open questions
- How is an ingredient without an amount stored ("pepper to taste")? Today an ingredient requires a quantity.
- How are spoons and cups converted for foods kept in grams, such as pesto? Conversion is a Postgres rule (ADR-0017).
- Which JSON-LD parsing library for Deno? (retrieve options at implementation time)
