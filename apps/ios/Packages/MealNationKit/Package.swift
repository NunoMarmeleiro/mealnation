// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "MealNationKit",
  // macOS is listed only so `swift test` runs on a Mac without a simulator.
  platforms: [.iOS(.v18), .macOS(.v15)],
  products: [
    .library(name: "Domain", targets: ["Domain"])
  ],
  targets: [
    .target(name: "Domain"),
    .testTarget(name: "DomainTests", dependencies: ["Domain"]),
  ]
)
