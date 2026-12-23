#if canImport(UIKit)
import UIKit
import XCTest
import SXXWElementsUIKit

final class GlassSurfaceTests: XCTestCase {
    @MainActor func testAutomaticEffectAndLegacyFallback() {
        let effect = SXXWSystemTheme.floatingEffect(tintColor: .systemOrange)
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            XCTAssertEqual((effect as? UIGlassEffect)?.tintColor, .systemOrange)
        } else {
            XCTAssertTrue(effect is UIBlurEffect)
        }
        #else
        XCTAssertTrue(effect is UIBlurEffect)
        #endif
        for style in [UIBlurEffect.Style.systemThinMaterial, .systemMaterial, .systemChromeMaterial, .systemThickMaterial] {
            XCTAssertTrue(SXXWSystemTheme.floatingEffect(fallback: style, prefersGlass: false) is UIBlurEffect)
        }
    }

    @MainActor func testSurfacePreservesContentAndRestoresContrastAfterModeChanges() {
        let surface = SXXWGlassSurface(fallback: .systemMaterial, opaqueColor: .systemBackground, cornerRadius: 16)
        let control = UIButton()
        surface.contentView.addSubview(control)
        surface.materialMode = .opaque
        XCTAssertNil(surface.effect)
        XCTAssertEqual(surface.backgroundColor, .systemBackground)
        surface.materialMode = .compatible
        if !UIAccessibility.isReduceTransparencyEnabled {
            XCTAssertTrue(surface.effect is UIBlurEffect)
            XCTAssertEqual(surface.backgroundColor, .clear)
        }
        surface.materialMode = .automatic
        NotificationCenter.default.post(name: UIAccessibility.reduceTransparencyStatusDidChangeNotification, object: nil)
        if UIAccessibility.isReduceTransparencyEnabled {
            XCTAssertNil(surface.effect)
            XCTAssertEqual(surface.backgroundColor, .systemBackground)
        } else {
            XCTAssertNotNil(surface.effect)
            #if compiler(>=6.2)
            if #available(iOS 26, *) { XCTAssertTrue(surface.effect is UIGlassEffect) }
            #endif
        }
        XCTAssertTrue(surface.contentView === control.superview)
        XCTAssertEqual(surface.layer.cornerRadius, 16)
    }

    @MainActor func testLoadingPillUsesOneFloatingLayerAndActionsKeepTheirTitles() {
        let pill = SXXWLoadingPill(theme: SXXWSystemTheme.makeTheme())
        XCTAssertEqual(pill.subviews.filter { $0 is SXXWGlassSurface }.count, 1)
        if #available(iOS 15, *) {
            for prominent in [false, true] {
                var config = SXXWSystemElements.glassButton(prominent: prominent)
                config.title = "Action"
                XCTAssertEqual(UIButton(configuration: config).configuration?.title, "Action")
            }
        }
    }
}
#endif
