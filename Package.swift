// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "TheHunt",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TheHunt",
            path: "Sources/TheHunt",
            swiftSettings: [.unsafeFlags(["-Ounchecked"], .when(configuration: .release))]
        )
    ]
)
