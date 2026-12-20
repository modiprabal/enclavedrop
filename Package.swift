// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "EnclaveDrop",
    platforms: [
        .macOS("15.0")
    ],
    products: [
        .executable(name: "EnclaveDrop", targets: ["EnclaveDrop"])
    ],
    targets: [
        .executableTarget(
            name: "EnclaveDrop",
            path: "Sources/EnclaveDrop"
        )
    ]
)
