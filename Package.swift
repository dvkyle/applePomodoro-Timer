// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "FirstCC",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "FirstCC", targets: ["FirstCC"])
    ],
    targets: [
        .executableTarget(
            name: "FirstCC",
            swiftSettings: [.enableExperimentalFeature("BareSlashRegexLiterals")]
        )
    ]
)
