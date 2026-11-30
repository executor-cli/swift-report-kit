// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "swift-report-kit",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "ReportKit", targets: ["ReportKit"])
    ],
    targets: [
        .target(
            name: "ReportKit",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "ReportKitTests",
            dependencies: [.target(name: "ReportKit")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
