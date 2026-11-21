// swift-tools-version:5.9
// SayAheadCore: the app's pure logic (tiles, board, meaning guard, template sentence, prompt
// rendering). It has no UIKit or Firebase dependencies, so it is tested with `swift test` on Linux
// CI against the same vectors as the web app (shared/eval/guard-cases.json).
import PackageDescription

let package = Package(
    name: "SayAheadCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SayAheadCore", targets: ["SayAheadCore"]),
    ],
    targets: [
        .target(name: "SayAheadCore"),
        .testTarget(name: "SayAheadCoreTests", dependencies: ["SayAheadCore"]),
    ]
)
