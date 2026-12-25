// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "KeepAwake",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "KeepAwake", targets: ["KeepAwake"]),
        .library(name: "KeepAwakeCore", targets: ["KeepAwakeCore"])
    ],
    targets: [
        .target(
            name: "KeepAwakeCore",
            path: "Sources/KeepAwakeCore"
        ),
        .executableTarget(
            name: "KeepAwake",
            dependencies: ["KeepAwakeCore"],
            path: "Sources/KeepAwake"
        ),
        .testTarget(
            name: "KeepAwakeCoreTests",
            dependencies: ["KeepAwakeCore"],
            path: "Tests/KeepAwakeCoreTests"
        )
    ]
)

