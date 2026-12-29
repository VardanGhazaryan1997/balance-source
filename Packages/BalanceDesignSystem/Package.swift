// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceDesignSystem",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceDesignSystem", targets: ["BalanceDesignSystem"])
    ],
    targets: [
        .target(
            name: "BalanceDesignSystem"
        ),
        .testTarget(
            name: "BalanceDesignSystemTests",
            dependencies: [
                "BalanceDesignSystem"
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
