// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "JazzCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "JazzCore", targets: ["JazzCore"])],
    targets: [
        .target(name: "JazzCore"),
        .testTarget(name: "JazzCoreTests", dependencies: ["JazzCore"]),
    ]
)
