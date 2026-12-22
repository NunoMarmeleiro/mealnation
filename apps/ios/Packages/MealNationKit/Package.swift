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
    .library(name: "Domain", targets: ["Domain"]),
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
    .target(name: "Domain"),
    // Sign-in state and screens. Talks to auth only through the `SessionClient` protocol.
    .target(name: "Session"),
    // The Settings tab: the signed-in user's profile and households.
    .target(name: "Settings", dependencies: ["Domain"]),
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
        "Domain", "Session", "Settings", "APIClient", openAPIRuntime,
        .product(name: "Supabase", package: "supabase-swift"),
      ]),
    .testTarget(name: "DomainTests", dependencies: ["Domain"]),
    .testTarget(name: "SessionTests", dependencies: ["Session"]),
    .testTarget(name: "SettingsTests", dependencies: ["Settings", "Domain"]),
    .testTarget(name: "APIClientTests", dependencies: ["APIClient", openAPIRuntime, httpTypes]),
    .testTarget(
      name: "SupabaseBackendTests",
      dependencies: ["SupabaseBackend", "APIClient", "Domain", openAPIRuntime, httpTypes]),
  ]
)
