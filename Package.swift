// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "GovConAI",
    platforms: [
        .macOS(.v14) // Targeting macOS 14 (Sonoma) as baseline, compatible with 15/16
    ],
    products: [
        .executable(name: "GovConAI", targets: ["GovConAI"])
    ],
    dependencies: [
        // GRDB.swift for SQLite
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "6.29.0"),
        // MLX Swift for Local AI
        .package(url: "https://github.com/ml-explore/mlx-swift", from: "0.10.0"),
        // HuggingFace Tokenizers
        .package(url: "https://github.com/huggingface/swift-transformers", from: "0.1.0")
    ],
    targets: [
        .executableTarget(
            name: "GovConAI",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift"),
                .product(name: "MLX", package: "mlx-swift"),
                .product(name: "MLXRandom", package: "mlx-swift"),
                .product(name: "MLXNN", package: "mlx-swift"),
                .product(name: "Transformers", package: "swift-transformers")
            ],
            path: "GovConAI",
            exclude: ["Resources/Info.plist"],
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist", "-Xlinker", "GovConAI/Resources/Info.plist"]),
                .unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__entitlements", "-Xlinker", "GovConAI/Resources/GovConAI.entitlements"])
            ]
        ),
        .testTarget(
            name: "GovConAITests",
            dependencies: ["GovConAI"]
        )
    ]
)
