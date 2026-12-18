// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SimplePaySDK",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "SimplePaySDK", targets: ["SimplePaySDK", "SimplePaySDKDependencies"])
    ],
    dependencies: [
        .package(url: "https://github.com/otpm/simplepay-kmp-ios-sdk.git", exact: "1.2.1")
    ],
    targets: [
        .binaryTarget(
            name: "SimplePaySDK",
            url: "https://github.com/otpm/simplepay-ios-sdk/releases/download/v1.0.0/SimplePaySDK.xcframework.zip",
            checksum: "8ff9b4639737325b80aec8ecac45fdaa99e05c07f5a6a47065ec1e4ba5f8167c"
        ),
        .target(
            name: "SimplePaySDKDependencies",
            dependencies: [.product(name: "SimplePayKmpSdk", package: "simplepay-kmp-ios-sdk")],
            path: "Sources/SimplePaySDKDependencies"
        )
    ]
)
