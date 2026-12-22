// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NuboScroll",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ScrollCore"),
        .target(name: "UpdateCore"),
        .executableTarget(name: "NuboScroll", dependencies: ["ScrollCore", "UpdateCore"]),
        .testTarget(name: "ScrollCoreTests", dependencies: ["ScrollCore"]),
        .testTarget(name: "UpdateCoreTests", dependencies: ["UpdateCore"]),
    ]
)
