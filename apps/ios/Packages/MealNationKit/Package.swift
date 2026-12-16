// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "MealNationKit",
  // macOS is listed only so `swift test` runs on a Mac without a simulator.
  platforms: [.iOS(.v18), .macOS(.v15)],
  products: [
    .library(name: "Domain", targets: ["Domain"]),
    .library(name: "Session", targets: ["Session"]),
    .library(name: "SupabaseBackend", targets: ["SupabaseBackend"]),
  ],
  dependencies: [
    .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.55.8")
  ],
  targets: [
    .target(name: "Domain"),
    // Sign-in state and screens. Talks to auth only through the `SessionClient` protocol.
    .target(name: "Session"),
    // The only target that knows supabase-swift.
    .target(
      name: "SupabaseBackend",
      dependencies: ["Session", .product(name: "Supabase", package: "supabase-swift")]),
    .testTarget(name: "DomainTests", dependencies: ["Domain"]),
    .testTarget(name: "SessionTests", dependencies: ["Session"]),
    .testTarget(name: "SupabaseBackendTests", dependencies: ["SupabaseBackend"]),
  ]
)
