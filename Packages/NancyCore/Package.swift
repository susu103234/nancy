// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NancyCore",
    platforms: [
        .iOS(.v18),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "NancyCore",
            targets: ["NancyCore"]
        ),
    ],
    targets: [
        .target(
            name: "NancyCore",
            path: "Sources/NancyCore"
        ),
        .testTarget(
            name: "NancyCoreTests",
            dependencies: ["NancyCore"],
            path: "Tests/NancyCoreTests"
        ),
    ]
)
