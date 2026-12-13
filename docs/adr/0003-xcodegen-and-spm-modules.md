# ADR-0003: Generate the Xcode project with XcodeGen; keep code in a local Swift package

- Status: Accepted
- Date: 2026-12-12

## Context

`project.pbxproj` is a large generated file that agents edit badly and that causes merge conflicts. Agents work best with plain text and fast tests.

## Decision

- `apps/ios/project.yml` (XcodeGen) is the source of truth; `MealNation.xcodeproj` and `MealNation/Info.plist` are generated and gitignored.
- The app target is only a shell (`MealNationApp`, `RootView`). Everything else lives in `apps/ios/Packages/MealNationKit`, with one SPM target per concern: `Domain` now, then `APIClient` and one module per feature (`PlanFeature`, `RecipesFeature`, `StockFeature`, ...).
- `MealNationKit` also declares macOS so `swift test` runs without a simulator.

## Consequences

- After cloning, or after adding or removing files in the app target, run `xcodegen generate`.
- Module boundaries are enforced by the compiler.
- Swift Testing macros need a full Xcode install; Command Line Tools alone cannot run the tests.

## Alternatives considered

- Tuist: more powerful, but heavier (its own toolchain manager and project DSL) than this project needs.
- Committed `.xcodeproj`: merge conflicts, and agents editing pbxproj by hand.
