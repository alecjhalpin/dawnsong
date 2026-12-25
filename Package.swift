// swift-tools-version:5.9
// The app target compiles Dawnsong/Core directly. This package exists so the puzzle engine,
// game rules and level generator can be built and tested without a Mac.
import PackageDescription

let package = Package(
    name: "DawnsongCore",
    products: [.library(name: "DawnsongCore", targets: ["DawnsongCore"])],
    targets: [
        .target(name: "DawnsongCore", path: "Dawnsong/Core"),
        .executableTarget(name: "levelgen", dependencies: ["DawnsongCore"], path: "Tools/levelgen"),
        .testTarget(name: "DawnsongCoreTests", dependencies: ["DawnsongCore"], path: "CoreTests"),
    ]
)
