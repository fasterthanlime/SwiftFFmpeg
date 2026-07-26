// swift-tools-version:5.10
// The swift-tools-version declares the minimum version of Swift required to build this package.
// Modified by the Continuum project: the package deployment floor follows Continuum.

import PackageDescription

let package = Package(
  name: "SwiftFFmpeg",
  platforms: [
    .macOS("27.0")
  ],
  products: [
    .library(
      name: "SwiftFFmpeg",
      targets: ["SwiftFFmpeg"]
    ),
    .executable(
      name: "ContinuumFFmpegProbe",
      targets: ["ContinuumFFmpegProbe"]
    ),
  ],
  targets: [
    .binaryTarget(
      name: "CFFmpeg",
      path: "Artifacts/CFFmpeg.xcframework"
    ),
    .target(
      name: "SwiftFFmpeg",
      dependencies: ["CFFmpeg"],
      linkerSettings: [
        .linkedLibrary("z")
      ]
    ),
    .executableTarget(
      name: "Examples",
      dependencies: ["SwiftFFmpeg"]
    ),
    .executableTarget(
      name: "ContinuumFFmpegProbe",
      dependencies: ["SwiftFFmpeg"]
    ),
    .testTarget(
      name: "Tests",
      dependencies: ["SwiftFFmpeg"]
    ),
  ]
)
