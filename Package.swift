// swift-tools-version: 5.9
import PackageDescription

// ClaudeMacKit: the code every Claude-made Mac app shares, kept once.
//
// Apps do not depend on this package. scripts/kit-sync.sh copies Sources/ClaudeMacKit
// into each app's Vendor/ClaudeMacKit, and the app compiles that copy as source
// (a SwiftPM target, or part of a swiftc file glob). This package exists to
// build and test the sources once, in one place.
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
