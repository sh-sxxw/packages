#if canImport(UIKit)
import UIKit
import XCTest
import SXXWElementsUIKit

final class GlassSurfaceTests: XCTestCase {
    #if os(iOS)
    @MainActor func testSheetBackgroundPreservesNavigationAndDetents() throws {
        guard #available(iOS 15, *) else { throw XCTSkip("Requires sheet detents") }
        let content = UITableViewController(style: .insetGrouped)
        let nav = UINavigationController(rootViewController: content)
        nav.modalPresentationStyle = .pageSheet
        let sheet = try XCTUnwrap(nav.sheetPresentationController)
        sheet.detents = [.medium(), .large()]
        sheet.selectedDetentIdentifier = .large
        sheet.prefersGrabberVisible = true
        for _ in 0 ..< 2 { SXXWSystemElements.applySheetBackground(to: sheet) }
        XCTAssertEqual(nav.view.backgroundColor, .clear)
        XCTAssertTrue(nav.topViewController === content)
        XCTAssertEqual(sheet.detents.map(\.identifier), [.medium, .large])
        XCTAssertEqual(sheet.selectedDetentIdentifier, .large)
        XCTAssertTrue(sheet.prefersGrabberVisible)
        let surfaces = nav.view.subviews.compactMap { $0 as? SXXWGlassSurface }
        XCTAssertEqual(surfaces.count, 1)
        if !UIAccessibility.isReduceTransparencyEnabled {
            #if compiler(>=6.2)
            if #available(iOS 26, *) {
                let tint = try XCTUnwrap((surfaces.first?.effect as? UIGlassEffect)?.tintColor)
                for style in [UIUserInterfaceStyle.light, .dark] {
                    let traits = UITraitCollection(userInterfaceStyle: style)
                    XCTAssertEqual(tint.resolvedColor(with: traits),
                                   UIColor.systemBackground.resolvedColor(with: traits).withAlphaComponent(0.32))
                }
                #if compiler(>=6.2.1) && !targetEnvironment(macCatalyst)
                if #available(iOS 26.1, *) {
                    XCTAssertEqual((sheet.backgroundEffect as? UIGlassEffect)?.tintColor, tint)
                }
                #endif
            } else {
                XCTAssertTrue(surfaces.first?.effect is UIBlurEffect)
            }
            #else
            XCTAssertTrue(surfaces.first?.effect is UIBlurEffect)
            #endif
        }
    }

    @MainActor func testSheetSurfaceFollowsTheViewportWithoutInterceptingTouches() throws {
        guard #available(iOS 15, *) else { throw XCTSkip("Requires sheet detents") }
        let root = UIScrollView(frame: CGRect(x: 0, y: 0, width: 390, height: 500))
        root.contentSize = CGSize(width: 390, height: 1200)
        let button = UIButton()
        root.addSubview(button)
        let page = UIViewController()
        page.view = root
        page.modalPresentationStyle = .pageSheet
        let sheet = try XCTUnwrap(page.sheetPresentationController)
        for _ in 0 ..< 2 { SXXWSystemElements.applySheetBackground(to: sheet) }
        let surface = try XCTUnwrap(root.subviews.first as? SXXWGlassSurface)
        XCTAssertEqual(root.subviews.filter { $0 is SXXWGlassSurface }.count, 1)
        XCTAssertFalse(surface.isUserInteractionEnabled)
        XCTAssertTrue(button.superview === root)
        root.contentOffset.y = 160
        root.frame.size.height = 750
        root.layoutIfNeeded()
        XCTAssertEqual(surface.frame, root.bounds)
        if UIAccessibility.isReduceTransparencyEnabled {
            XCTAssertEqual(surface.backgroundColor, .systemGroupedBackground)
        } else {
            surface.materialMode = .compatible
            XCTAssertTrue(surface.effect is UIBlurEffect)
        }
    }
    #endif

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
