// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RomTools",
    platforms: [.macOS(.v13)],
    products: [.library(name: "RomToolsCore", targets: ["RomToolsCore"])],
    targets: [
        .target(name: "RomToolsCore"),
        .testTarget(name: "RomToolsCoreTests", dependencies: ["RomToolsCore"]),
    ]
)
