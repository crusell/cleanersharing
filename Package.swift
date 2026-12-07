// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RegionShare",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "RegionShareCore"),
        .executableTarget(
            name: "RegionShare",
            dependencies: ["RegionShareCore"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "RegionShareCoreTests", dependencies: ["RegionShareCore"]),
    ]
)
