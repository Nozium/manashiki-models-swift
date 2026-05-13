// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Manashiki",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .visionOS(.v1),
        .tvOS(.v17),
    ],
    products: [
        .library(name: "Manashiki", targets: ["Manashiki"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-crypto.git", from: "3.0.0"),
    ],
    targets: [
        .target(
            name: "Manashiki",
            dependencies: [
                .product(name: "Crypto", package: "swift-crypto"),
            ],
            path: "Sources/Manashiki"
        ),
        .testTarget(
            name: "ManashikiTests",
            dependencies: ["Manashiki"],
            path: "Tests/ManashikiTests"
        ),
    ]
)
