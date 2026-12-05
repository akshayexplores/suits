// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Suits",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "SuitsCore", targets: ["SuitsCore"]),
        .executable(name: "suits", targets: ["suits"]),
    ],
    targets: [
        .target(name: "SuitsCore"),
        .executableTarget(name: "suits", dependencies: ["SuitsCore"]),
        // Self-test runner: Swift Testing is unavailable without full Xcode.
        .executableTarget(name: "suits-selftest", dependencies: ["SuitsCore"]),
                 .executableTarget(name: "SuitsApp", dependencies: ["SuitsCore"]),
    ],
    swiftLanguageModes: [.v5]
)
