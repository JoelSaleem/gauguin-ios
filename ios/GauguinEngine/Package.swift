// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GauguinEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "GauguinEngine", targets: ["GauguinEngine"]),
    ],
    targets: [
        .target(name: "GauguinEngine", resources: [.copy("Resources/difficulty-ratings.yml")]),
        .testTarget(
            name: "GauguinEngineTests",
            dependencies: ["GauguinEngine"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
