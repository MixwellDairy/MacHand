// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MacHand",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "MacHand",
            targets: ["MacHand"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/google/mediapipe-tasks-vision", from: "0.10.0")
    ],
    targets: [
        .target(
            name: "MacHand",
            dependencies: [
                .product(name: "MediaPipeTasksVision", package: "mediapipe-tasks-vision")
            ],
            path: "Sources/MacHand",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "MacHandTests",
            dependencies: ["MacHand"],
            path: "Tests/MacHandTests"
        )
    ]
)
