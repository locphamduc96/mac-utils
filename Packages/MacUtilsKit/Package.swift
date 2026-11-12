// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MacUtilsKit",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "VietTyping", targets: ["VietTyping"]),
        .library(name: "MacUtilsCore", targets: ["MacUtilsCore"])
    ],
    targets: [
        // Foundation only: shared by the app and the input source.
        .target(name: "VietTyping"),
        // Pure logic of the app (layouts, pointer and scroll math, settings values), testable without the app.
        .target(name: "MacUtilsCore", dependencies: ["VietTyping"]),
        .testTarget(name: "VietTypingTests", dependencies: ["VietTyping", "MacUtilsCore"]),
        .testTarget(name: "MacUtilsCoreTests", dependencies: ["MacUtilsCore"])
    ]
)
