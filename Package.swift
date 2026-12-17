// swift-tools-version: 6.0
import PackageDescription

let features = [
    "AdCreation", "AdPreview", "Analytics", "Authentication", "Home",
    "MetaAds", "MyAds", "Profile", "VideoEditor"
]
let appOnly = [
    "App/HooklyApp.swift", "App/MainTabView.swift", "App/RootView.swift",
    "Services/Media", "Shared", "Resources"
] + features.map { "Features/\($0)/Views" }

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
            exclude: appOnly + ["Hookly.xcodeproj", "README.md"],
            sources: ["App", "Models", "Features", "Services", "MockData"]
        )
    ]
)
