// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "MealNationKit",
  // macOS is listed only so `swift test` runs on a Mac without a simulator.
  platforms: [.iOS(.v18), .macOS(.v15)],
  products: [
    .library(name: "Domain", targets: ["Domain"]),
    .library(name: "Session", targets: ["Session"]),
  ],
  targets: [
    .target(name: "Domain"),
    // Sign-in state and screens. Talks to auth only through the `SessionClient` protocol.
    .target(name: "Session"),
    .testTarget(name: "DomainTests", dependencies: ["Domain"]),
    .testTarget(name: "SessionTests", dependencies: ["Session"]),
  ]
)
