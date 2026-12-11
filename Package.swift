// swift-tools-version: 5.9
import PackageDescription

// ClaudeMacKit: the code every Claude-made Mac app shares, kept once.
//
// SwiftPM apps depend on it by relative path. Apps built with a plain swiftc
// file glob link the static library instead: scripts/build-static.sh prints
// the -I and -L flags they need.
let package = Package(
    name: "ClaudeMacKit",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "ClaudeMacKit", type: .static, targets: ["ClaudeMacKit"]),
    ],
    targets: [
        .target(name: "ClaudeMacKit", path: "Sources/ClaudeMacKit"),
        .testTarget(
            name: "ClaudeMacKitTests",
            dependencies: ["ClaudeMacKit"],
            path: "Tests/ClaudeMacKitTests"
        ),
    ]
)
