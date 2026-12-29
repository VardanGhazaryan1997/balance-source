// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalancePersistence",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalancePersistence", targets: ["BalancePersistence"])
    ],
    dependencies: [
        .package(path: "../BalanceDomain")
    ],
    targets: [
        .target(
            name: "BalancePersistence",
            dependencies: [
                .product(name: "BalanceDomain", package: "BalanceDomain")
            ]
        ),
        .testTarget(
            name: "BalancePersistenceTests",
            dependencies: [
                "BalancePersistence"
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
