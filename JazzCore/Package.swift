// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "JazzCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "JazzCore", targets: ["JazzCore"])],
    targets: [
        .target(name: "CAtomics"),
        .target(name: "JazzCore", dependencies: ["CAtomics"]),
        .testTarget(name: "JazzCoreTests", dependencies: ["JazzCore"]),
    ]
)
