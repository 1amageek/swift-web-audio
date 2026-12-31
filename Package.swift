// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "SwiftWebAudio",
    products: [
        .library(name: "WebAudio", targets: ["WebAudio", "WebBindings"])
    ],
    targets: [
        .target(name: "WebBindings", swiftSettings: [.enableExperimentalFeature("Extern")]),
        .target(name: "WebAudio", dependencies: ["WebBindings"],
                swiftSettings: [.enableExperimentalFeature("Extern")])
    ]
)
