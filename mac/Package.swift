// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Deskmates",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Deskmates", targets: ["Deskmates"]),
    ],
    targets: [
        .target(name: "DeskmatesCore"),
        .executableTarget(name: "Deskmates", dependencies: ["DeskmatesCore"]),
        .testTarget(name: "DeskmatesCoreTests", dependencies: ["DeskmatesCore"]),
    ]
)
