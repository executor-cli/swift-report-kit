// swift-tools-version: 6.0

import PackageDescription

let gitProviderKit = "swift-git-provider-kit"
let settings: [SwiftSetting] = [.swiftLanguageMode(.v5)]

let package = Package(
    name: "swift-report-kit",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "ReportKit", targets: ["ReportKit"]),
        .library(name: "ReportKitCI", targets: ["ReportKitCI"]),
        .library(name: "ReportKitGitHub", targets: ["ReportKitGitHub"]),
        .library(name: "ReportKitGitLab", targets: ["ReportKitGitLab"]),
        .library(name: "ReportKitPullRequest", targets: ["ReportKitPullRequest"])
    ],
    dependencies: [
        .package(url: "https://github.com/amine2233/swift-git-provider-kit", from: "1.1.0")
    ],
    targets: [
        .target(name: "ReportKit", swiftSettings: settings),
        .target(name: "ReportKitCI", dependencies: ["ReportKit"], swiftSettings: settings),
        .target(name: "ReportKitGitHub", dependencies: ["ReportKit", "ReportKitCI"], swiftSettings: settings),
        .target(name: "ReportKitGitLab", dependencies: ["ReportKit", "ReportKitCI"], swiftSettings: settings),
        .target(
            name: "ReportKitPullRequest",
            dependencies: [
                "ReportKit",
                "ReportKitCI",
                .product(name: "GitProviderModel", package: gitProviderKit),
                .product(name: "GitProviderNetwork", package: gitProviderKit)
            ],
            swiftSettings: settings
        ),
        .testTarget(name: "ReportKitTests", dependencies: ["ReportKit"], swiftSettings: settings),
        .testTarget(name: "ReportKitCITests", dependencies: ["ReportKitCI"], swiftSettings: settings),
        .testTarget(name: "ReportKitGitHubTests", dependencies: ["ReportKitGitHub"], swiftSettings: settings),
        .testTarget(name: "ReportKitGitLabTests", dependencies: ["ReportKitGitLab"], swiftSettings: settings),
        .testTarget(
            name: "ReportKitPullRequestTests",
            dependencies: [
                "ReportKitPullRequest",
                .product(name: "GitProviderModel", package: gitProviderKit),
                .product(name: "GitProviderNetwork", package: gitProviderKit)
            ],
            swiftSettings: settings
        )
    ]
)
