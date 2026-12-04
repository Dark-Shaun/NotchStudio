// swift-tools-version: 6.0
import PackageDescription

let strictSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
]

let package = Package(
    name: "NotchStudio",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "IslandKit", targets: ["IslandKit"]),
        .library(name: "IslandUI", targets: ["IslandUI"]),
        .executable(name: "NotchStudio", targets: ["NotchStudio"]),
    ],
    targets: [
        // Pure logic: Foundation and CoreGraphics only. No UI frameworks.
        .target(name: "IslandKit", swiftSettings: strictSettings),
        // SwiftUI views. Pure functions of their inputs: no windows, no app state.
        .target(name: "IslandUI", dependencies: ["IslandKit"], swiftSettings: strictSettings),
        // The app: window, StudioModel, menus, file panels. Thin.
        .executableTarget(
            name: "NotchStudio",
            dependencies: ["IslandKit", "IslandUI"],
            swiftSettings: strictSettings
        ),
        .testTarget(name: "IslandKitTests", dependencies: ["IslandKit"], swiftSettings: strictSettings),
        .testTarget(
            name: "IslandUITests",
            dependencies: ["IslandUI", "IslandKit"],
            exclude: ["__Snapshots__"],
            swiftSettings: strictSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)
