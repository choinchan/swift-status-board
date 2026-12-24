// swift-tools-version:5.9
import PackageDescription

var products: [Product] = [
    .library(name: "StatusRules", targets: ["StatusRules"]),
]

var targets: [Target] = [
    .target(name: "StatusRules"),
    .testTarget(name: "StatusRulesTests", dependencies: ["StatusRules"]),
]

// SwiftUI가 없는 곳(리눅스)에서는 화면 타깃을 빼고 규칙만 만든다
#if canImport(SwiftUI)
products.append(.library(name: "StatusBoard", targets: ["StatusBoard"]))
targets.append(.target(name: "StatusBoard", dependencies: ["StatusRules"]))
targets.append(.testTarget(name: "StatusBoardTests", dependencies: ["StatusBoard", "StatusRules"]))
#endif

let package = Package(
    name: "swift-status-board",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: products,
    targets: targets
)
