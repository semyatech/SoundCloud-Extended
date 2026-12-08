// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SoundCloudMac",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "SoundCloudMac", targets: ["SoundCloudMac"])
    ],
    targets: [
        .executableTarget(
            name: "SoundCloudMac",
            path: "Sources/SoundCloudMac"
        )
    ]
)
