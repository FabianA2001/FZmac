// swift-tools-version:6.0
import PackageDescription

// Deployment target macOS 26 (see spec/decisions/ADR-0005-deployment-target.md).
let package = Package(
    name: "FZmac",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "FZCore", targets: ["FZCore"]),
        .executable(name: "FZWindowManager", targets: ["FZWindowManager"]),
        .executable(name: "FZZoneEditor", targets: ["FZZoneEditor"]),
    ],
    targets: [
        .target(name: "FZCore", swiftSettings: [.swiftLanguageMode(.v5)]),
        .target(name: "FZPlatform", dependencies: ["FZCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
        .executableTarget(name: "FZWindowManager", dependencies: ["FZCore", "FZPlatform"],
                          swiftSettings: [.swiftLanguageMode(.v5)]),
        .executableTarget(name: "FZZoneEditor", dependencies: ["FZCore", "FZPlatform"],
                          swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "FZCoreTests", dependencies: ["FZCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
