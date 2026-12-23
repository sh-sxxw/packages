#if canImport(UIKit)
import UIKit
import XCTest
import SXXWElementsUIKit

final class ColorSwatchTests: XCTestCase {
    @MainActor func testSelectionAndReusePreserveSampleAndRefreshTheme() throws {
        let theme = SXXWUIKitTheme(configuration: .init(mode: .light))
        let swatch = SXXWColorSwatch(theme: theme)
        swatch.backgroundColor = .magenta
        XCTAssertEqual(swatch.layer.borderWidth, 1)
        XCTAssertEqual(swatch.layer.borderColor, theme.resolve(for: swatch.traitCollection).color(.borderPrimary).cgColor)

        swatch.border = .selected()
        let overrides = try SXXWThemeOverrides(scalars: ["radius.r8": 7])
            .withColor(.brandDefault, SXXWColor(hex: "#2657DD"))
        try theme.controller.update(.init(mode: .dark, dark: overrides))
        XCTAssertEqual(swatch.layer.borderWidth, 2)
        XCTAssertEqual(swatch.layer.borderColor, theme.resolve(for: swatch.traitCollection).color(.brandDefault).cgColor)
        XCTAssertEqual(swatch.layer.cornerRadius, 7)
        swatch.border = .none
        try theme.controller.setMode(.light)
        XCTAssertEqual(swatch.layer.borderWidth, 0)
        XCTAssertEqual(swatch.backgroundColor, .magenta)
    }

    @MainActor func testDynamicOutlineFollowsWindowAppearance() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let host = UIViewController()
        window.rootViewController = host
        let swatch = SXXWColorSwatch(border: .outline(.separator), cornerRadius: 12, theme: SXXWUIKitTheme())
        host.view.addSubview(swatch)
        window.isHidden = false
        defer { window.isHidden = true }
        for style in [UIUserInterfaceStyle.light, .dark, .light] {
            window.overrideUserInterfaceStyle = style
            window.layoutIfNeeded()
            XCTAssertEqual(swatch.traitCollection.userInterfaceStyle, style)
            XCTAssertEqual(swatch.layer.borderColor, UIColor.separator.resolvedColor(with: swatch.traitCollection).cgColor)
            XCTAssertEqual(swatch.layer.cornerRadius, 12)
        }
    }
}
#endif
