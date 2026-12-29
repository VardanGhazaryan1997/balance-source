// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceAnalytics",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceAnalytics", targets: ["BalanceAnalytics"])
    ],
    dependencies: [
        .package(path: "../BalanceDomain"),
        .package(path: "../BalanceMockData"),
    ],
    targets: [
        .target(
            name: "BalanceAnalytics",
            dependencies: [
                .product(name: "BalanceDomain", package: "BalanceDomain")
            ]
        ),
        .testTarget(
            name: "BalanceAnalyticsTests",
            dependencies: [
                "BalanceAnalytics",
                .product(name: "BalanceMockData", package: "BalanceMockData"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
