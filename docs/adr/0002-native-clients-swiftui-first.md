# ADR-0002: Build native clients, SwiftUI on iOS first, Kotlin/Compose on Android later

- Status: Accepted; partly replaced by [ADR-0017](0017-business-rules-in-postgres.md)
- Date: 2026-12-12

## Context

The app depends on the camera (barcodes, receipts, fridge photos), is used one-handed in kitchens and supermarkets, and may later use HealthKit / Health Connect. The developer uses an iPhone 16 Pro and chose native apps over React Native or Flutter.

## Decision

- iOS first: Swift 6 (strict concurrency), SwiftUI, Observation (`@Observable`) view models, iOS 18 minimum, Swift Testing.
- Android second (M10): Kotlin + Jetpack Compose, consuming the same OpenAPI contract and Supabase tables.
- Clients stay thin: shared business logic lives on the server or in SQL (see ADR-0008), so the second client does not re-implement it.

## Consequences

- Best access to VisionKit, camera and share extensions; no bridge layer.
- Two UI codebases eventually, which is why logic must not live in the clients.
- iOS 18 minimum allows the `Tab` API, SwiftData and recent Observation features.

## Alternatives considered

- React Native / Expo: one codebase, but the developer rejected it and camera-heavy flows need native modules anyway.
- Kotlin Multiplatform for shared logic: adds a build system and interop cost; moving logic to the server achieves the sharing more simply.
