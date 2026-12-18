# F04: Recipes

- Status: Draft
- Milestone: M1 (manual create and edit), M3 (import), M9 (generate and discover)
- Depends on: F01 (foods seed)

## Problem
Users find recipes everywhere and lose them. The calendar is built from recipes, so they come first. They must be in a structured form (foods + quantities, servings, fridge and freezer shelf life) for prep sessions, coverage, deductions, shopping and nutrition to work.

## User stories
- As a user, I create a recipe by hand: ingredients from the foods list, servings, steps, times, and how long it keeps in the fridge and freezer.
- As a user, I share a recipe page from Safari or another app to MealNation and it is imported.
- As a user, I paste a URL to import.
- As a user, I edit an imported recipe (ingredients, servings, steps, times).
- As a user, I ask for a recipe that uses what I have and fits my diet and time.
- As a user, I filter my recipes by diet, time, protein per serving, and (once stock is tracked) coverage.

## Acceptance criteria
- [ ] Recipes can be created and edited by hand in M1, with ingredients picked from `foods` in canonical units.
- [ ] A recipe stores optional fridge and freezer shelf life in days, used for batch eat-by dates (F06).
- [ ] Import uses JSON-LD when present (no LLM call) and falls back to `recipe-extract` otherwise (ADR-0012).
- [ ] Each ingredient is normalised to quantity + canonical unit + matched food; unmatched ones are flagged in the review.
- [ ] The imported recipe is a proposal; saving requires confirmation.
- [ ] Per-serving nutrition is computed in SQL from ingredients.
- [ ] Recipes conflicting with the diet profile are labelled (and hidden from plan generation).
- [ ] Share Extension target exists in `project.yml` and hands the URL to the app.

## Data
`recipes`, `recipe_ingredients`, `recipe_steps`; view `recipe_nutrition`.

## API
RPC `save_recipe(payload)` saves the recipe, its ingredients and its steps atomically, for manual recipes and confirmed proposals alike (ADR-0017). `POST /api/recipes/import` → proposal; `POST /api/recipes/generate` → proposal (M9).

## AI usage
`recipe-extract` (fallback import), `recipe-generate` (M9).

## Out of scope
Public recipe sharing between households; video recipe import.

## Ownership
A recipe has an author (the user who wrote or imported it) and is seen by the members of the author's households. Only the author edits or deletes it; other members plan and cook with it. It survives the author's deletion, shown as by a deleted user. Publishing recipes beyond the household is a possible future social feature.

## Open questions
- Which JSON-LD parsing library for Deno? (retrieve options at implementation time)
