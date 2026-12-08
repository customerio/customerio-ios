// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "XcodeFloorConsumer",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(name: "XcodeFloorConsumer", targets: ["XcodeFloorConsumer"])
    ],
    dependencies: [
        // CI replaces the version with the release under test.
        .package(url: "https://github.com/customerio/customerio-ios.git", exact: "5.4.5")
    ],
    targets: [
        .target(
            name: "XcodeFloorConsumer",
            dependencies: [
                .product(name: "DataPipelines", package: "customerio-ios")
            ]
        )
    ]
)
