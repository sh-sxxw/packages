import XCTest
import UIKit
import CoreText
import SXXWThemeUIKit
@testable import ThemeCatalog

final class CatalogTypographyTests: XCTestCase {
    @MainActor
    func testPreloadedSampleInheritsWindowThemeAndKeepsInputAfterReplacement() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let page = ThemeSampleController()
        page.loadViewIfNeeded()
        func textField(in view: UIView) -> UITextField? {
            if let field = view as? UITextField { return field }
            return view.subviews.lazy.compactMap { textField(in: $0) }.first
        }
        let input = try XCTUnwrap(textField(in: page.view))
        input.text = "保留输入"
        let first = SXXWUIKitTheme(configuration: .init(mode: .light))
        window.sxxwTheme = first
        window.rootViewController = UINavigationController(rootViewController: page)
        window.makeKeyAndVisible()
        defer { window.isHidden = true; window.rootViewController = nil }
        window.layoutIfNeeded()
        XCTAssertTrue(page.theme === first)

        let brand = try SXXWThemeOverrides.empty.withColor(.brandDefault, SXXWColor(hex: "#E9BC77"))
        let second = SXXWUIKitTheme(configuration: .init(mode: .dark, dark: brand))
        window.sxxwTheme = second
        XCTAssertTrue(page.theme === second)
        XCTAssertTrue(textField(in: page.view) === input)
        XCTAssertEqual(input.text, "保留输入")
        XCTAssertEqual(input.tintColor, second.resolve(for: page.traitCollection).color(.brandDefault))
    }

    @MainActor
    func testModeSelectorUsesHostBrandAndInkAcrossAppearanceChanges() throws {
        let light = try SXXWThemeOverrides.empty
            .withColor(.brandDefault, SXXWColor(hex: "#FFE090"))
            .withColor(.brandDefaultInk, SXXWColor(hex: "#302000"))
        let dark = try SXXWThemeOverrides.empty
            .withColor(.brandDefault, SXXWColor(hex: "#183748"))
            .withColor(.brandDefaultInk, SXXWColor(hex: "#A0E4FF"))
        let theme = SXXWUIKitTheme(configuration: .init(mode: .light, light: light, dark: dark))
        let page = ThemeSampleController(theme: theme)
        page.loadViewIfNeeded()

        func modeSelector(in view: UIView) -> UISegmentedControl? {
            if view.accessibilityIdentifier == "theme.mode" { return view as? UISegmentedControl }
            return view.subviews.lazy.compactMap { modeSelector(in: $0) }.first
        }
        let selector = try XCTUnwrap(modeSelector(in: page.view))
        for mode in [SXXWThemeMode.light, .dark] {
            try theme.controller.setMode(mode)
            let resolved = theme.resolve(for: page.traitCollection)
            XCTAssertEqual(selector.selectedSegmentTintColor, resolved.color(.brandDefault))
            let titleColor = selector.titleTextAttributes(for: .selected)?[.foregroundColor] as? UIColor
            XCTAssertEqual(titleColor, resolved.color(.brandDefaultInk))
        }
    }

    @MainActor
    func testBundledFontCoversCatalogChineseAndUsesRequestedWeights() throws {
        let theme = SXXWUIKitTheme(configuration: .init(fontFamily: CatalogTypography.fallbackPostScriptName))
        let resolved = theme.resolve(for: .init(preferredContentSizeCategory: .large))
        for (role, expectedWeight) in [(SXXWTextRole.bodyLarge, 400.0), (.headlineMedium, 500.0)] {
            let font = resolved.font(role, scaled: false)
            XCTAssertTrue(CatalogTypography.canRender(CatalogTypography.chineseSample, font: font))
            let variations = (CTFontCopyVariation(font) as? [NSNumber: NSNumber]) ?? [:]
            print("CATALOG_FONT role=\(role.rawValue) name=\(font.fontName) variation=\(variations) traits=\(CTFontCopyTraits(font))")
            XCTAssertEqual(variations[NSNumber(value: 0x77676874)]?.doubleValue, expectedWeight)
        }
        let systemWorks = [UIFont.Weight.regular, .medium].allSatisfy {
            CatalogTypography.canRender(CatalogTypography.chineseSample, font: .systemFont(ofSize: 16, weight: $0), usingSystemFallback: true)
        }
        print("CATALOG_FONT systemCoversChinese=\(systemWorks) selected=\(CatalogTypography.selectedFontFamily ?? "system")")
        XCTAssertEqual(CatalogTypography.selectedFontFamily, systemWorks ? nil : CatalogTypography.fallbackPostScriptName)
        let actual = SXXWUIKitTheme(configuration: CatalogTypography.configuration()).resolve(for: .init())
        for (role, expectedWeight) in [(SXXWTextRole.bodyLarge, 400.0), (.headlineMedium, 500.0)] {
            let font = actual.font(role, scaled: false)
            XCTAssertTrue(CatalogTypography.canRender(CatalogTypography.chineseSample, font: font, usingSystemFallback: actual.configuration.fontFamily == nil))
            if actual.configuration.fontFamily == CatalogTypography.fallbackPostScriptName {
                let values = (CTFontCopyVariation(font) as? [NSNumber: NSNumber]) ?? [:]
                XCTAssertEqual(values[NSNumber(value: 0x77676874)]?.doubleValue, expectedWeight)
            }
        }
        let largeTraits = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let large = theme.resolve(for: largeTraits).font(.bodyLarge)
        XCTAssertEqual(large.pointSize, UIFontMetrics(forTextStyle: .body).scaledValue(for: 16, compatibleWith: largeTraits), accuracy: 0.01)
        XCTAssertEqual((CTFontCopyVariation(large) as? [NSNumber: NSNumber])?[NSNumber(value: 0x77676874)]?.doubleValue, 400)
        let roundedOverrides = try SXXWThemeOverrides.empty.withScalar("font.weight.body", 650)
        let rounded = SXXWUIKitTheme(configuration: .init(light: roundedOverrides, fontFamily: CatalogTypography.fallbackPostScriptName))
            .resolve(for: .init()).font(.bodyLarge, scaled: false)
        XCTAssertEqual((CTFontCopyVariation(rounded) as? [NSNumber: NSNumber])?[NSNumber(value: 0x77676874)]?.doubleValue, 700)
        print("CATALOG_FONT requestedWeight=650 actualVariation=\(String(describing: CTFontCopyVariation(rounded)))")
    }

    @MainActor
    func testOldPreferencesRestoreAndResetKeepHostFontPolicy() async throws {
        let key = "catalog.font-test.\(UUID().uuidString)"
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let storage = CatalogPreferenceStorage(key: key)
        let overrides = try SXXWThemeOverrides.empty.withScalar("font.size.s16", 19)
        let previous = SXXWThemeController(initial: .init(mode: .dark, dark: overrides), storage: storage)
        try previous.persist()
        await previous.flush()

        let current = SXXWThemeController(initial: CatalogTypography.configuration(), storage: storage)
        try await current.restore()
        XCTAssertEqual(current.configuration.mode, .dark)
        XCTAssertEqual(current.configuration.dark, overrides)
        XCTAssertEqual(current.configuration.fontFamily, CatalogTypography.selectedFontFamily)
        let theme = SXXWUIKitTheme(controller: current)
        let restoredFont = theme.resolve(for: .init()).font(.bodyLarge, scaled: false)
        XCTAssertEqual(restoredFont.pointSize, 19)
        XCTAssertTrue(CatalogTypography.canRender(CatalogTypography.chineseSample, font: restoredFont, usingSystemFallback: current.configuration.fontFamily == nil))
        try current.reset()
        XCTAssertEqual(current.configuration.mode, .system)
        XCTAssertEqual(current.configuration.fontFamily, CatalogTypography.selectedFontFamily)
        let resetFont = theme.resolve(for: .init()).font(.bodyLarge, scaled: false)
        XCTAssertEqual(resetFont.pointSize, 16)
        XCTAssertTrue(CatalogTypography.canRender(CatalogTypography.chineseSample, font: resetFont, usingSystemFallback: current.configuration.fontFamily == nil))
        await current.flush()
    }
}
