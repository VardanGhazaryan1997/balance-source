// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceMockData",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceMockData", targets: ["BalanceMockData"])
    ],
    dependencies: [
        .package(path: "../BalanceDomain")
    ],
    targets: [
        .target(
            name: "BalanceMockData",
            dependencies: [
                .product(name: "BalanceDomain", package: "BalanceDomain")
            ]
        ),
        .testTarget(
            name: "BalanceMockDataTests",
            dependencies: [
                "BalanceMockData"
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
