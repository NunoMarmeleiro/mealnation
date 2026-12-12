# ADR-0012: Import recipes from schema.org JSON-LD first and fall back to the LLM

- Status: Accepted
- Date: 2026-12-12

## Context

Users find recipes in Safari, Instagram and blogs. Most recipe sites embed schema.org `Recipe` JSON-LD. LLM calls cost quota and can hallucinate quantities.

## Decision

- An iOS Share Extension and an in-app "paste URL" both call `POST /api/recipes/import`.
- The server fetches the page and parses JSON-LD `Recipe` with an established parser; only if that is absent does it run the `recipe-extract` task on the cleaned page text.
- Ingredients are normalised (quantity, canonical unit, Food match) and returned as a proposal for review.
- AI discovery ("find me a 20-minute high-protein vegan dinner") and generation from stock come later, behind a `RecipeSearchProvider` interface, so the search backend (an LLM's web search tool, a search API) can be swapped.

## Consequences

- Most imports cost no AI quota and are exact.
- The share extension is a second app target in `project.yml`.

## Alternatives considered

- LLM for every import: costlier and less accurate.
- Scraping specific sites: brittle and legally grey.
