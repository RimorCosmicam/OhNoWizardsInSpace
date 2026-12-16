// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "TheHunt",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TheHunt",
            path: "Sources/TheHunt",
            swiftSettings: [.unsafeFlags(["-Ounchecked"], .when(configuration: .release))],
            linkerSettings: [
                .linkedLibrary("opengl32", .when(platforms: [.windows])),
                .linkedLibrary("winmm", .when(platforms: [.windows])),
                .linkedLibrary("user32", .when(platforms: [.windows])),
                .linkedLibrary("gdi32", .when(platforms: [.windows])),
                .linkedLibrary("dwmapi", .when(platforms: [.windows])),
            ]
        )
    ]
)
