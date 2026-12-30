// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Klarity",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Klarity", targets: ["Klarity"])
    ],
    targets: [
        .executableTarget(
            name: "Klarity",
            path: "Sources/Klarity"
        )
    ]
)
