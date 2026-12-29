// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceSynchronization",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceSynchronization", targets: ["BalanceSynchronization"])
    ],
    dependencies: [
        .package(path: "../BalanceDomain")
    ],
    targets: [
        .target(
            name: "BalanceSynchronization",
            dependencies: [
                .product(name: "BalanceDomain", package: "BalanceDomain")
            ]
        ),
        .testTarget(
            name: "BalanceSynchronizationTests",
            dependencies: [
                "BalanceSynchronization"
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
