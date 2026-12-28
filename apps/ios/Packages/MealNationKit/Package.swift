// swift-tools-version: 6.0
import PackageDescription

let openAPIRuntime = Target.Dependency.product(
  name: "OpenAPIRuntime", package: "swift-openapi-runtime")
let httpTypes = Target.Dependency.product(name: "HTTPTypes", package: "swift-http-types")

let package = Package(
  name: "MealNationKit",
  // macOS is listed only so `swift test` runs on a Mac without a simulator.
  platforms: [.iOS(.v18), .macOS(.v15)],
  products: [
    .library(name: "Households", targets: ["Households"]),
    .library(name: "PlanFeature", targets: ["PlanFeature"]),
    .library(name: "Session", targets: ["Session"]),
    .library(name: "Settings", targets: ["Settings"]),
    .library(name: "SupabaseBackend", targets: ["SupabaseBackend"]),
  ],
  dependencies: [
    .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.55.8"),
    .package(url: "https://github.com/apple/swift-openapi-generator.git", from: "1.14.4"),
    .package(url: "https://github.com/apple/swift-openapi-runtime.git", from: "1.13.4"),
    .package(url: "https://github.com/apple/swift-openapi-urlsession.git", from: "1.4.0"),
    .package(url: "https://github.com/apple/swift-http-types.git", from: "1.8.0"),
  ],
  targets: [
    // What no feature owns. Depends on nothing (ADR-0020).
    .target(name: "Common"),
    // Sign-in state and screens. Talks to auth only through the `SessionClient` protocol.
    .target(name: "Session", dependencies: ["Common"]),
    // Which household the app shows, for every feature that needs it.
    .target(name: "Households", dependencies: ["Common"]),
    // The Plan tab: the calendar with the household's meals.
    .target(name: "PlanFeature", dependencies: ["Common"]),
    // The Settings tab: the signed-in user's profile and households.
    .target(name: "Settings", dependencies: ["Common"]),
    // The client generated at build time from contracts/openapi.json (symlinked into the target).
    .target(
      name: "APIClient",
      dependencies: [
        openAPIRuntime, httpTypes,
        .product(name: "OpenAPIURLSession", package: "swift-openapi-urlsession"),
      ],
      plugins: [.plugin(name: "OpenAPIGenerator", package: "swift-openapi-generator")]),
    // The only target that knows supabase-swift.
    .target(
      name: "SupabaseBackend",
      dependencies: [
        "Common", "Households", "PlanFeature", "Session", "Settings", "APIClient",
        openAPIRuntime,
        .product(name: "Supabase", package: "supabase-swift"),
      ]),
    .testTarget(name: "HouseholdsTests", dependencies: ["Households", "Common"]),
    .testTarget(name: "PlanFeatureTests", dependencies: ["PlanFeature", "Common"]),
    .testTarget(name: "SessionTests", dependencies: ["Session", "Common"]),
    .testTarget(name: "SettingsTests", dependencies: ["Settings", "Common"]),
    .testTarget(name: "APIClientTests", dependencies: ["APIClient", openAPIRuntime, httpTypes]),
    .testTarget(
      name: "SupabaseBackendTests",
      dependencies: ["SupabaseBackend", "Common"]),
  ]
)
