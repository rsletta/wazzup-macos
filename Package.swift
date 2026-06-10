// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "wazzup-macos",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "WazzupMacOSCore",
            targets: ["WazzupMacOSCore"]
        ),
        .executable(
            name: "wazzup-macos",
            targets: ["WazzupMacOS"]
        )
    ],
    targets: [
        .target(
            name: "WazzupMacOSCore"
        ),
        .executableTarget(
            name: "WazzupMacOS",
            dependencies: ["WazzupMacOSCore"]
        ),
        .testTarget(
            name: "WazzupMacOSCoreTests",
            dependencies: ["WazzupMacOSCore"]
        )
    ]
)
