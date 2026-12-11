// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "pendura_calendario",
    platforms: [.iOS("13.0")],
    products: [.library(name: "pendura-calendario", targets: ["pendura_calendario"])],
    dependencies: [.package(name: "FlutterFramework", path: "../FlutterFramework")],
    targets: [.target(name: "pendura_calendario", dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
    ])]
)
