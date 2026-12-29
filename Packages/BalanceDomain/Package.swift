// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "BalanceDomain",
    platforms: [
        .iOS(.v26),
        .watchOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "BalanceDomain", targets: ["BalanceDomain"])
    ],
    targets: [
        .target(
            name: "BalanceDomain"
        ),
        .testTarget(
            name: "BalanceDomainTests",
            dependencies: [
                "BalanceDomain"
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
