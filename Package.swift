// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Hookly",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Hookly", targets: ["Hookly"])
    ],
    targets: [
        .target(
            name: "Hookly",
            path: ".",
            exclude: ["Tests", "HooklyApp", "Hookly.xcodeproj"],
            sources: ["Models", "ViewModel"]
        ),
        .testTarget(name: "HooklyTests", dependencies: ["Hookly"], path: "Tests")
    ]
)
