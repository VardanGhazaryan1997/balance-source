// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceHealthKit",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceHealthKit", targets: ["BalanceHealthKit"])
    ],
    dependencies: [
        .package(path: "../BalanceDomain")
    ],
    targets: [
        .target(
            name: "BalanceHealthKit",
            dependencies: [
                .product(name: "BalanceDomain", package: "BalanceDomain")
            ]
        ),
        .testTarget(
            name: "BalanceHealthKitTests",
            dependencies: [
                "BalanceHealthKit"
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
