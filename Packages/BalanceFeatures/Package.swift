// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceFeatures",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceFeatures", targets: ["BalanceFeatures"])
    ],
    dependencies: [
        .package(path: "../BalanceAnalytics"),
        .package(path: "../BalanceDesignSystem"),
        .package(path: "../BalanceDomain"),
        .package(path: "../BalanceMockData"),
    ],
    targets: [
        .target(
            name: "BalanceFeatures",
            dependencies: [
                .product(name: "BalanceDomain", package: "BalanceDomain"),
                .product(name: "BalanceAnalytics", package: "BalanceAnalytics"),
                .product(name: "BalanceDesignSystem", package: "BalanceDesignSystem"),
            ]
        ),
        .testTarget(
            name: "BalanceFeaturesTests",
            dependencies: [
                "BalanceFeatures",
                .product(name: "BalanceMockData", package: "BalanceMockData"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
