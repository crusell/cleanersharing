// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CleanerSharing",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1"),
    ],
    targets: [
        .target(name: "CleanerSharingCore"),
        .executableTarget(
            name: "CleanerSharing",
            dependencies: ["CleanerSharingCore", .product(name: "Sparkle", package: "Sparkle")],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "CleanerSharingCoreTests", dependencies: ["CleanerSharingCore"]),
    ]
)
