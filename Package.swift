// swift-tools-version: 6.0

import PackageDescription

let kit = "swift-git-provider-kit"

let package = Package(
    name: "swift-report-kit",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "ReportKit", targets: ["ReportKit"]),
        .library(name: "ReportKitPublishing", targets: ["ReportKitPublishing"])
    ],
    dependencies: [
        .package(url: "https://github.com/amine2233/swift-git-provider-kit", from: "1.1.0")
    ],
    targets: [
        .target(
            name: "ReportKit",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .target(
            name: "ReportKitPublishing",
            dependencies: [
                .target(name: "ReportKit"),
                .product(name: "GitProviderModel", package: kit),
                .product(name: "GitProviderNetwork", package: kit)
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "ReportKitTests",
            dependencies: [.target(name: "ReportKit")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "ReportKitPublishingTests",
            dependencies: [
                .target(name: "ReportKitPublishing"),
                .product(name: "GitProviderModel", package: kit),
                .product(name: "GitProviderNetwork", package: kit)
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
