// swift-tools-version: 6.4
import PackageDescription

let kit: [Target.Dependency] = [
  .product(name: "JavaScriptKit", package: "JavaScriptKit"),
  .product(name: "JavaScriptEventLoop", package: "JavaScriptKit"),
]
let package = Package(
  name: "SwiftWebAudio",
  platforms: [.macOS(.v14)],
  products: [.library(name: "WebAudio", targets: ["WebAudio"])],
  dependencies: [.package(url: "https://github.com/swiftwasm/JavaScriptKit.git", exact: "0.66.0")],
  targets: [
    .target(name: "WebAudio", dependencies: kit),
    .executableTarget(
      name: "Integration", dependencies: ["WebAudio"] + kit,
      path: "Tests", exclude: ["browser.mjs", "build.sh", "processor.js", "suite.js"],
      linkerSettings: [
        .unsafeFlags(
          ["-Xclang-linker", "-mexec-model=reactor", "-Xlinker", "--export=exercise"],
          .when(platforms: [.wasi]))
      ]),
  ])
