# ADR-0010: Use USDA FoodData Central and Open Food Facts for nutrition data

- Status: Accepted
- Date: 2026-12-12

## Context

Gym users need accurate kcal and macros. Vegans and vegetarians need micronutrients (B12, iron, zinc, calcium, iodine, omega-3, vitamin D). The data must be free.

## Decision

- Generic foods: USDA FoodData Central (free API key, extensive micronutrients). Imported on demand into `foods` and cached.
- Packaged products: Open Food Facts by barcode (free, no key; send a descriptive User-Agent as their API asks). Stored in `products`, linked to a Food.
- Store nutrients per 100 g (or 100 ml) in canonical nutrient codes. The LLM may estimate missing values only when flagged as estimated.

## Consequences

- Micronutrient coverage is best for generic foods; packaged products often have only macros.
- The nutrient code list must be maintained in one place (SQL enum or table).

## Alternatives considered

- Commercial nutrition APIs (Edamam, Nutritionix): better coverage, but paid.
- LLM-only estimates: unreliable for micronutrients.
