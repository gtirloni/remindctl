// swift-tools-version: 6.3
import PackageDescription

let package = Package(
  name: "remindctl",
  platforms: [.macOS(.v26)],
  products: [
    .library(name: "RemindCore", targets: ["RemindCore"]),
    .executable(name: "remindctl", targets: ["remindctl"]),
  ],
  dependencies: [
    .package(url: "https://github.com/steipete/Commander.git", from: "0.2.0"),
  ],
  targets: [
    .target(
      name: "RemindCore",
      dependencies: [],
      linkerSettings: [
        .linkedFramework("EventKit"),
      ]
    ),
    .executableTarget(
      name: "remindctl",
      dependencies: [
        "RemindCore",
        .product(name: "Commander", package: "Commander"),
      ],
      exclude: [
        "Resources/Info.plist",
      ],
      linkerSettings: [
        .unsafeFlags([
          "-Xlinker", "-sectcreate",
          "-Xlinker", "__TEXT",
          "-Xlinker", "__info_plist",
          "-Xlinker", "Sources/remindctl/Resources/Info.plist",
        ]),
      ]
    ),
    .testTarget(
      name: "RemindCoreTests",
      dependencies: [
        "RemindCore",
        "TestSupport",
      ]
    ),
    .testTarget(
      name: "remindctlTests",
      dependencies: [
        "remindctl",
        "RemindCore",
        "TestSupport",
      ]
    ),
    .target(
      name: "TestSupport",
      dependencies: [
        "RemindCore",
      ],
      path: "Tests/TestSupport"
    ),
  ],
  swiftLanguageModes: [.v6]
)
