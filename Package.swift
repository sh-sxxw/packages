// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SXXWTheme",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "SXXWThemeCore", targets: ["SXXWThemeCore"]),
        .library(name: "SXXWThemeUIKit", targets: ["SXXWThemeUIKit"]),
        .library(name: "SXXWThemeSwiftUI", targets: ["SXXWThemeSwiftUI"]),
        .library(name: "SXXWElementsUIKit", targets: ["SXXWElementsUIKit"]),
        .library(name: "SXXWElementsSwiftUI", targets: ["SXXWElementsSwiftUI"]),
    ],
    targets: [
        .target(name: "SXXWThemeCore", path: "swift/Sources/SXXWThemeCore"),
        .target(name: "SXXWThemeUIKit", dependencies: ["SXXWThemeCore"], path: "swift/Sources/SXXWThemeUIKit"),
        .target(name: "SXXWThemeSwiftUI", dependencies: ["SXXWThemeUIKit"], path: "swift/Sources/SXXWThemeSwiftUI"),
        .target(name: "SXXWElementsUIKit", dependencies: ["SXXWThemeUIKit"], path: "swift/Sources/SXXWElementsUIKit"),
        .target(name: "SXXWElementsSwiftUI", dependencies: ["SXXWElementsUIKit", "SXXWThemeSwiftUI"], path: "swift/Sources/SXXWElementsSwiftUI"),
        .testTarget(name: "SXXWElementsTests", dependencies: ["SXXWElementsUIKit", "SXXWElementsSwiftUI"], path: "swift/Tests/SXXWElementsTests"),
        .testTarget(name: "SXXWThemeCoreTests", dependencies: ["SXXWThemeCore"], path: "swift/Tests/SXXWThemeCoreTests"),
        .testTarget(name: "SXXWThemeUIKitTests", dependencies: ["SXXWThemeUIKit", "SXXWThemeSwiftUI"], path: "swift/Tests/SXXWThemeUIKitTests"),
    ],
    swiftLanguageVersions: [.v5]
)
