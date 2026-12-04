// swift-tools-version: 6.0
// Renders the website pictures and the launch video from the app's real SwiftUI views.
// Kept out of the main package so the app never ships any of it. See README.md.
import PackageDescription

let package = Package(
    name: "LaunchRenderer",
    platforms: [.macOS(.v14)],
    dependencies: [.package(name: "NotchStudio", path: "..")],
    targets: [
        .executableTarget(
            name: "LaunchRenderer",
            dependencies: [
                .product(name: "IslandKit", package: "NotchStudio"),
                .product(name: "IslandUI", package: "NotchStudio"),
            ]
        )
    ],
    swiftLanguageModes: [.v6]
)
