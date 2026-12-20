// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "KestrelCore",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "KestrelCore", targets: ["KestrelCore"]),
    ],
    targets: [
        .target(name: "KestrelCore"),
        .testTarget(name: "KestrelCoreTests", dependencies: ["KestrelCore"]),
    ],
    swiftLanguageModes: [.v6]
)
