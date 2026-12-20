// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "CipherDrop",
    platforms: [
        .macOS("15.0")
    ],
    products: [
        .executable(name: "CipherDrop", targets: ["CipherDrop"])
    ],
    targets: [
        .executableTarget(
            name: "CipherDrop",
            path: "Sources/CipherDrop"
        )
    ]
)
