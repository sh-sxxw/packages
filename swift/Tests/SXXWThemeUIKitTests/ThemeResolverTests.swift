#if canImport(UIKit)
import XCTest
import UIKit
import SwiftUI
import SXXWThemeUIKit
import SXXWThemeSwiftUI

final class ThemeResolverTests: XCTestCase {
    @MainActor
    func testSystemModeUsesSuppliedTraitsAndExplicitModeWins() throws {
        let theme = SXXWUIKitTheme()
        let light = UITraitCollection(userInterfaceStyle: .light)
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        XCTAssertEqual(theme.resolve(for: light).appearance, .light)
        XCTAssertEqual(theme.resolve(for: dark).appearance, .dark)
        try theme.controller.setMode(.light)
        XCTAssertEqual(theme.resolve(for: dark).appearance, .light)
        let independent = SXXWUIKitTheme()
        XCTAssertEqual(independent.resolve(for: dark).appearance, .dark)
    }

    @MainActor
    func testAllGeneratedColorsAndRolesResolveIncludingLiteralAndAlpha() {
        let theme = SXXWUIKitTheme()
        for appearance in [UIUserInterfaceStyle.light, .dark] {
            let resolved = theme.resolve(for: UITraitCollection(userInterfaceStyle: appearance))
            for token in SXXWColorToken.allCases { XCTAssertTrue(resolved.rgba(token).alpha.isFinite) }
            for token in SXXWComponentColorToken.allCases { XCTAssertTrue(resolved.componentRGBA(token).alpha.isFinite) }
            for key in SXXWTokenData.lightSemanticColors.keys { XCTAssertNoThrow(try resolved.semanticRGBA(key)) }
        }
        let light = theme.resolve(for: UITraitCollection(userInterfaceStyle: .light))
        XCTAssertEqual(light.rgba(.brandDefaultOpacity).alpha, 0.18, accuracy: 1e-15)
    }

    @MainActor
    func testBrandOverrideRecomputesDerivedAndComponentReferences() throws {
        let red = try SXXWColor(hex: "#ff0000")
        let light = try SXXWThemeOverrides.empty.withColor(.brandDefault, red)
        let theme = SXXWUIKitTheme(configuration: .init(light: light))
        let resolved = theme.resolve(for: UITraitCollection(userInterfaceStyle: .light))
        XCTAssertEqual(resolved.rgba(.brandDefaultOpacity), try red.withAlpha(0.18))
        let explicit = try light.withColor(.brandDefaultOpacity, red.withAlpha(0.33))
        try theme.controller.update(.init(light: explicit))
        XCTAssertEqual(theme.resolve(for: UITraitCollection(userInterfaceStyle: .light)).rgba(.brandDefaultOpacity).alpha, 0.33)
    }

    @MainActor
    func testLocalOverridesDoNotMutateSharedConfiguration() throws {
        let theme = SXXWUIKitTheme()
        let local = try SXXWThemeOverrides.empty.withScalar("radius.button", 22)
        XCTAssertEqual(try theme.resolve(for: .init(), local: local).radius("button"), 22)
        XCTAssertEqual(try theme.resolve(for: .init()).radius("button"), 8)
        XCTAssertTrue(theme.controller.configuration.light.scalars.isEmpty)
    }

    @MainActor
    func testDynamicTypeScalesOnceUsingCurrentTraits() {
        let theme = SXXWUIKitTheme()
        let standard = theme.resolve(for: .init(preferredContentSizeCategory: .large))
        let large = theme.resolve(for: .init(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge))
        XCTAssertEqual(standard.font(.bodyMedium, scaled: false).pointSize, 14)
        XCTAssertGreaterThan(large.font(.bodyMedium).pointSize, standard.font(.bodyMedium).pointSize)
        XCTAssertEqual(large.font(.bodyMedium, scaled: false).pointSize, 14)
    }

    @MainActor
    func testStaticCustomFontKeepsFamilyAndDynamicTypeScaling() throws {
        let custom = try XCTUnwrap(UIFont(name: "HelveticaNeue", size: 16))
        let theme = SXXWUIKitTheme(configuration: .init(fontFamily: "HelveticaNeue"))
        let largeTraits = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let resolved = theme.resolve(for: largeTraits)
        XCTAssertEqual(resolved.font(.bodyLarge, scaled: false).familyName, custom.familyName)
        XCTAssertEqual(resolved.font(.bodyLarge, scaled: false).pointSize, 16)
        XCTAssertEqual(resolved.font(.bodyLarge).familyName, custom.familyName)
        XCTAssertEqual(resolved.font(.bodyLarge).pointSize,
                       UIFontMetrics(forTextStyle: .body).scaledFont(for: custom, compatibleWith: largeTraits).pointSize)
    }

    @MainActor
    func testFontScaleOverridePropagatesUnlessRoleIsExplicit() throws {
        let overrides = try SXXWThemeOverrides.empty.withScalar("font.size.s14", 18)
        let theme = SXXWUIKitTheme(configuration: .init(light: overrides))
        XCTAssertEqual(theme.resolve(for: .init()).font(.bodyMedium, scaled: false).pointSize, 18)
        XCTAssertEqual(theme.resolve(for: .init()).font(.titleSmall, scaled: false).pointSize, 18)
        let explicit = try overrides.withScalar("typography.bodyMedium.size", 20)
        try theme.controller.update(.init(light: explicit))
        XCTAssertEqual(theme.resolve(for: .init()).font(.bodyMedium, scaled: false).pointSize, 20)
    }

    @MainActor
    func testWeightAndLineHeightGroupsPropagateWithRolePrecedence() throws {
        let overrides = try SXXWThemeOverrides.empty
            .withScalar("font.weight.body", 700)
            .withScalar("font.lineHeight.tight", 1.5)
        let theme = SXXWUIKitTheme(configuration: .init(light: overrides))
        let resolved = theme.resolve(for: .init())
        XCTAssertTrue(resolved.font(.bodyMedium, scaled: false).fontDescriptor.symbolicTraits.contains(.traitBold))
        XCTAssertEqual(resolved.lineHeight(.bodyMedium), 1.5)
        let explicit = try overrides.withScalar("typography.bodyMedium.lineHeight", 1)
        try theme.controller.update(.init(light: explicit))
        XCTAssertEqual(theme.resolve(for: .init()).lineHeight(.bodyMedium), 1)
        XCTAssertEqual(theme.resolve(for: .init()).lineHeight(.bodySmall), 1.5)
    }

    @MainActor
    func testTypographyScalarsInheritFoundationOverrides() throws {
        let overrides = try SXXWThemeOverrides.empty
            .withScalar("font.size.s16", 19)
            .withScalar("font.weight.body", 650)
            .withScalar("font.weight.heading", 750)
            .withScalar("font.lineHeight.tight", 1.4)
        let theme = SXXWUIKitTheme(configuration: .init(light: overrides))
        let resolved = theme.resolve(for: .init(preferredContentSizeCategory: .large))

        XCTAssertEqual(try resolved.scalar("typography.bodyLarge.size"), 19)
        XCTAssertEqual(try resolved.scalar("typography.titleMedium.size"), 19)
        XCTAssertEqual(try resolved.scalar("typography.bodyLarge.weight"), 650)
        XCTAssertEqual(try resolved.scalar("typography.labelSmall.weight"), 650)
        XCTAssertEqual(try resolved.scalar("typography.titleMedium.weight"), 750)
        XCTAssertEqual(try resolved.scalar("typography.bodyLarge.lineHeight"), 1.4)
        XCTAssertEqual(try resolved.scalar("typography.titleMedium.lineHeight"), 1.4)
        XCTAssertEqual(Double(resolved.fontSize(.bodyLarge)), try resolved.scalar("typography.bodyLarge.size"))
        XCTAssertEqual(Double(resolved.lineHeight(.bodyLarge)), try resolved.scalar("typography.bodyLarge.lineHeight"))
        XCTAssertEqual(resolved.font(.bodyLarge, scaled: false).pointSize, 19)
        XCTAssertTrue(resolved.font(.bodyLarge, scaled: false).fontDescriptor.symbolicTraits.contains(.traitBold))
        XCTAssertThrowsError(try resolved.scalar("typography.unknown.size"))
    }

    @MainActor
    func testTypographyScalarRoleOverridesWinOverLocalFoundationOverrides() throws {
        let inherited = try SXXWThemeOverrides.empty
            .withScalar("typography.bodyLarge.size", 21)
            .withScalar("typography.bodyLarge.weight", 450)
            .withScalar("typography.bodyLarge.lineHeight", 1.8)
        let local = try SXXWThemeOverrides.empty
            .withScalar("font.size.s16", 23)
            .withScalar("font.weight.body", 850)
            .withScalar("font.lineHeight.tight", 1.1)
        let theme = SXXWUIKitTheme(configuration: .init(light: inherited))
        let resolved = try theme.resolve(for: .init(), local: local)
        XCTAssertEqual(try resolved.scalar("typography.bodyLarge.size"), 21)
        XCTAssertEqual(try resolved.scalar("typography.bodyLarge.weight"), 450)
        XCTAssertEqual(try resolved.scalar("typography.bodyLarge.lineHeight"), 1.8)
        XCTAssertEqual(try resolved.scalar("typography.titleMedium.size"), 23)
        XCTAssertEqual(try resolved.scalar("typography.bodyMedium.weight"), 850)
        XCTAssertEqual(try resolved.scalar("typography.titleMedium.lineHeight"), 1.1)

        let explicit = try local
            .withScalar("typography.bodyLarge.size", 25)
            .withScalar("typography.bodyLarge.weight", 550)
            .withScalar("typography.bodyLarge.lineHeight", 2)
        let changed = try theme.resolve(for: .init(), local: explicit)
        XCTAssertEqual(try changed.scalar("typography.bodyLarge.size"), 25)
        XCTAssertEqual(try changed.scalar("typography.bodyLarge.weight"), 550)
        XCTAssertEqual(try changed.scalar("typography.bodyLarge.lineHeight"), 2)
        let cleared = try explicit
            .withScalar("typography.bodyLarge.size", nil)
            .withScalar("typography.bodyLarge.weight", nil)
            .withScalar("typography.bodyLarge.lineHeight", nil)
        let restored = try theme.resolve(for: .init(), local: cleared)
        XCTAssertEqual(try restored.scalar("typography.bodyLarge.size"), 21)
        XCTAssertEqual(try restored.scalar("typography.bodyLarge.weight"), 450)
        XCTAssertEqual(try restored.scalar("typography.bodyLarge.lineHeight"), 1.8)
    }

    @MainActor
    func testTypographyScalarsRemainUnscaledAndSnapshotIsolated() throws {
        let light = try SXXWThemeOverrides.empty.withScalar("font.size.s16", 19)
        let dark = try SXXWThemeOverrides.empty.withScalar("font.size.s16", 22)
        let theme = SXXWUIKitTheme(configuration: .init(light: light, dark: dark))
        let lightTraits = UITraitCollection(traitsFrom: [
            .init(userInterfaceStyle: .light),
            .init(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge),
        ])
        let snapshot = theme.resolve(for: lightTraits)
        XCTAssertEqual(try snapshot.scalar("typography.bodyLarge.size"), 19)
        XCTAssertEqual(snapshot.font(.bodyLarge, scaled: false).pointSize, 19)
        XCTAssertGreaterThan(snapshot.font(.bodyLarge).pointSize, 19)
        XCTAssertEqual(try theme.resolve(for: .init(userInterfaceStyle: .dark)).scalar("typography.bodyLarge.size"), 22)

        try theme.controller.update(.init(light: light.withScalar("font.size.s16", 25), dark: dark))
        XCTAssertEqual(try theme.resolve(for: lightTraits).scalar("typography.bodyLarge.size"), 25)
        XCTAssertEqual(try snapshot.scalar("typography.bodyLarge.size"), 19)
    }

    @MainActor
    func testInheritedAndLocalBreakpointCompositionIsValidated() throws {
        let inherited = try SXXWThemeOverrides.empty.withScalar("breakpoint.mobile", 1000)
        let local = try SXXWThemeOverrides.empty.withScalar("breakpoint.tablet", 900)
        let theme = SXXWUIKitTheme(configuration: .init(light: inherited))
        XCTAssertThrowsError(try theme.resolve(for: .init(), local: local))
        XCTAssertEqual(theme.resolve(for: .init()).widthClass(for: 1000), "mobile")
    }

    @MainActor
    func testNativeHostRetainsInputAndSelectionDuringThemeChange() throws {
        let theme = SXXWUIKitTheme()
        let host = InputHost(theme: theme)
        host.loadViewIfNeeded()
        host.input.text = "保留编辑"
        let start = host.input.position(from: host.input.beginningOfDocument, offset: 2)!
        host.input.selectedTextRange = host.input.textRange(from: start, to: start)
        try theme.controller.setMode(.dark)
        XCTAssertEqual(host.input.text, "保留编辑")
        XCTAssertEqual(host.input.offset(from: host.input.beginningOfDocument, to: host.input.selectedTextRange!.start), 2)
        XCTAssertEqual(host.overrideUserInterfaceStyle, .dark)
        host.stopObservingTheme()
        XCTAssertFalse(theme.controller.isDisposed)
    }

    @MainActor
    func testRebindingScopePreservesNativeControlsAndDetachesOldScope() throws {
        let old = SXXWUIKitTheme()
        let current = SXXWUIKitTheme(configuration: .init(mode: .light))
        let host = InputHost(theme: old)
        host.loadViewIfNeeded()
        host.input.text = "kept"
        host.setTheme(current)
        try old.controller.setMode(.dark)
        XCTAssertTrue(host.theme === current)
        XCTAssertEqual(host.overrideUserInterfaceStyle, .light)
        XCTAssertEqual(host.input.text, "kept")
        try current.controller.setMode(.dark)
        XCTAssertEqual(host.overrideUserInterfaceStyle, .dark)
    }

    @MainActor
    private final class InputHost: SXXWThemeViewController {
        let input = UITextField()
        override func viewDidLoad() { super.viewDidLoad(); view.addSubview(input) }
        override func applyTheme(_ resolved: SXXWResolvedTheme) {
            super.applyTheme(resolved)
            input.textColor = resolved.color(.contentPrimary)
            input.font = resolved.font(.bodyMedium)
        }
    }
}
#endif
