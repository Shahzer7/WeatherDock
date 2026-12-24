// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "WeatherDock", platforms: [.macOS(.v14)], products: [.executable(name: "WeatherDock", targets: ["WeatherDock"]), .library(name: "WeatherDockCore", targets: ["WeatherDockCore"])], targets: [.target(name: "WeatherDockCore"), .executableTarget(name: "WeatherDock", dependencies: ["WeatherDockCore"]), .testTarget(name: "WeatherDockCoreTests", dependencies: ["WeatherDockCore", "WeatherDock"])])
