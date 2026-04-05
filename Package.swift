// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "Cleo3D",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "Cleo3DCore", targets: ["Cleo3DCore"]),
        .library(name: "Cleo3DImportExport", targets: ["Cleo3DImportExport"]),
    ],
    targets: [
        // Core domain logic — no UI, no Metal, no I/O
        .target(
            name: "Cleo3DCore",
            path: "Cleo3DCore/Sources"
        ),

        // Import/export adapters
        .target(
            name: "Cleo3DImportExport",
            dependencies: ["Cleo3DCore"],
            path: "Cleo3DImportExport/Sources"
        ),

        // Unit tests
        .testTarget(
            name: "Cleo3DTests",
            dependencies: ["Cleo3DCore", "Cleo3DImportExport"],
            path: "Cleo3DTests/Unit"
        ),

        // Benchmarks
        .testTarget(
            name: "Cleo3DBenchmarks",
            dependencies: ["Cleo3DCore"],
            path: "Cleo3DBenchmarks"
        ),
    ]
)
