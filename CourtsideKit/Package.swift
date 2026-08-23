// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CourtsideKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "CourtsideEngine", targets: ["CourtsideEngine"]),
        .library(name: "CourtsideUI", targets: ["CourtsideUI"]),
    ],
    targets: [
        .target(name: "CourtsideEngine"),
        .target(name: "CourtsideUI", dependencies: ["CourtsideEngine"]),
        .testTarget(name: "CourtsideEngineTests", dependencies: ["CourtsideEngine"]),
    ]
)
