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
    targets: [
        .target(
            name: "Manashiki",
            path: "Sources/Manashiki"
        ),
        .testTarget(
            name: "ManashikiTests",
            dependencies: ["Manashiki"],
            path: "Tests/ManashikiTests"
        ),
    ]
)
