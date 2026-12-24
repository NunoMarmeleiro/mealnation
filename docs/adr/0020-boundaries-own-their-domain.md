# ADR-0020: Each iOS feature owns its domain types

- Status: Accepted
- Date: 2026-12-24

Changes the module layout of [ADR-0018](0018-ios-feature-modules.md); its other rules stand.

## Context

ADR-0018 put types shared by features in one `Domain` module. In practice it held every feature's types, used by one feature or none, so each feature could see all of them and no boundary owned its own.

## Decision

- **One module per feature, two folders**: `Domain/` holds the feature's types, its error and its repository protocols. `UI/` holds Views, ViewModels and Stores.
- **`Domain/` stays clean**: it imports only Foundation, `Common` and other features. `scripts/check_feature_errors.pl` enforces this, because the compiler doesn't separate folders of one module.
- **Types that several features use** belong to the feature that owns the concept. Foods, Recipes and Stock are each a boundary: Foods owns `Food`, and Recipes and Stock import it instead of copying it or keeping only its name.
- **Imports between features** are for domain types only, and go one way; Swift packages reject a cycle. The shell still connects screens.
- **`Common`** holds only what no feature owns, such as why a request failed. It is created with its first type and depends on nothing.
- **`SupabaseBackend`** stays one module with a folder per feature.
- **An `Application/` folder** is added to a feature only when two of its ViewModels need the same logic.

## Consequences

- A feature's types, errors and protocols are found in one place, and other features see them only through a dependency declared in `Package.swift`.
- Importing a feature for its domain types also makes its public Views visible. Using only the domain types is a review rule, not a compiler one.
- A type is added with the feature that needs it, so the unused `DietType`, `MeasureUnit` and `StockLocation` are gone until then.

## Alternatives considered

- Keep the shared `Domain` module: simplest imports, but no ownership.
- Two modules per feature (`FoodsDomain`, `Foods`): the compiler would enforce every rule, at twice the modules.
- Domain, Application, Infrastructure and Presentation in every feature: a ViewModel already is the application layer of its screen, and the business rules are in Postgres ([ADR-0017](0017-business-rules-in-postgres.md)).
- Each feature declares its own small copy of a food: fully separate features, but several versions of one concept.
