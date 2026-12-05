// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ShijiCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v13)
    ],
    products: [
        .library(name: "ShijiCore", targets: ["ShijiCore"])
    ],
    targets: [
        .target(name: "ShijiCore"),
        .testTarget(name: "ShijiCoreTests", dependencies: ["ShijiCore"])
    ]
)
