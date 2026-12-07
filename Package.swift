// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CleanerSharing",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "CleanerSharingCore"),
        .executableTarget(
            name: "CleanerSharing",
            dependencies: ["CleanerSharingCore"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "CleanerSharingCoreTests", dependencies: ["CleanerSharingCore"]),
    ]
)
