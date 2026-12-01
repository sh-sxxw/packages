// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SXXWTheme",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "SXXWThemeCore", targets: ["SXXWThemeCore"]),
        .library(name: "SXXWThemeUIKit", targets: ["SXXWThemeUIKit"]),
        .library(name: "SXXWThemeSwiftUI", targets: ["SXXWThemeSwiftUI"]),
    ],
    targets: [
        .target(name: "SXXWThemeCore", path: "swift/Sources/SXXWThemeCore"),
        .target(name: "SXXWThemeUIKit", dependencies: ["SXXWThemeCore"], path: "swift/Sources/SXXWThemeUIKit"),
        .target(name: "SXXWThemeSwiftUI", dependencies: ["SXXWThemeUIKit"], path: "swift/Sources/SXXWThemeSwiftUI"),
        .testTarget(name: "SXXWThemeCoreTests", dependencies: ["SXXWThemeCore"], path: "swift/Tests/SXXWThemeCoreTests"),
        .testTarget(name: "SXXWThemeUIKitTests", dependencies: ["SXXWThemeUIKit", "SXXWThemeSwiftUI"], path: "swift/Tests/SXXWThemeUIKitTests"),
    ],
    swiftLanguageVersions: [.v5]
)
