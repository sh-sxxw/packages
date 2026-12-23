#if canImport(UIKit)
import UIKit
import XCTest
import SXXWElementsUIKit

final class SystemElementsTests: XCTestCase {
    @MainActor func testNativeCardAndEmbeddedControlsShareRadiusAndAppearance() throws {
        let first = SXXWSystemTheme.makeTheme()
        let second = SXXWSystemTheme.makeTheme()
        try first.controller.setMode(.dark)
        let surface = UIStackView()
        let child = UILabel()
        surface.addArrangedSubview(child)
        SXXWSystemElements.applyCard(to: surface)
        XCTAssertTrue(surface.arrangedSubviews.first === child)
        XCTAssertFalse(surface.clipsToBounds)
        XCTAssertEqual(surface.layer.cornerCurve, .continuous)
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let resolved = second.resolve(for: traits)
            XCTAssertEqual(resolved.appearance, style == .dark ? .dark : .light)
            XCTAssertEqual(surface.layer.cornerRadius, try resolved.radius("card"))
            XCTAssertEqual(surface.layer.cornerRadius, 16)
            let actual = try XCTUnwrap(surface.backgroundColor?.resolvedColor(with: traits))
            XCTAssertEqual(actual, UIColor.secondarySystemGroupedBackground.resolvedColor(with: traits))
            var red: CGFloat = 0
            XCTAssertTrue(actual.getRed(&red, green: nil, blue: nil, alpha: nil))
            XCTAssertEqual(Double(red), resolved.rgba(.backgroundCard).red, accuracy: 0.001)
        }
        SXXWSystemElements.applyCard(to: surface, backgroundColor: .clear)
        XCTAssertEqual(surface.backgroundColor, .clear)
        XCTAssertEqual(first.preferredUserInterfaceStyle, .dark)
        XCTAssertEqual(try SXXWUIKitTheme().resolve(for: .init()).radius("card"), 8)
    }

    @MainActor func testCardWrapsMultilineContentAtHostWidth() {
        let message = SXXWSystemElements.emptyLabel()
        message.text = String(repeating: "Long localized message ", count: 8)
        let card = SXXWSystemElements.card(content: message)
        func height(_ width: CGFloat) -> CGFloat {
            card.systemLayoutSizeFitting(CGSize(width: width, height: 0), withHorizontalFittingPriority: .required,
                                         verticalFittingPriority: .fittingSizeLevel).height
        }
        XCTAssertGreaterThan(height(220), height(520))
        XCTAssertEqual(card.padding, 14)
        XCTAssertEqual(card.layer.cornerRadius, 16)
    }

    @MainActor func testStateAndBadgeAdaptWithoutChangingContent() {
        let label = SXXWSystemElements.emptyLabel()
        XCTAssertEqual(label.textAlignment, .center)
        XCTAssertEqual(label.numberOfLines, 0)
        XCTAssertTrue(label.adjustsFontForContentSizeCategory)
        let badge = SXXWPaddedLabel()
        badge.numberOfLines = 0
        badge.text = "Long localized message with multiple words"
        badge.applyPillStyle(tint: .systemOrange)
        XCTAssertEqual(badge.layer.cornerRadius, 6)
        XCTAssertEqual(badge.textColor, .systemOrange)
        XCTAssertEqual(badge.backgroundColor, UIColor.systemOrange.withAlphaComponent(0.12))
        let plain = UILabel()
        plain.text = badge.text
        plain.font = badge.font
        XCTAssertEqual(badge.intrinsicContentSize.width, plain.intrinsicContentSize.width + 16, accuracy: 0.5)
        XCTAssertEqual(badge.intrinsicContentSize.height, plain.intrinsicContentSize.height + 8, accuracy: 0.5)
        let wide = badge.fittingSize(maxWidth: 520)
        let narrow = badge.fittingSize(maxWidth: 110)
        XCTAssertGreaterThan(narrow.height, wide.height)
        XCTAssertLessThanOrEqual(narrow.width, 110)
        XCTAssertEqual(badge.fittingSize(maxWidth: 0).width, 0)
        badge.applyPillStyle()
        XCTAssertEqual(badge.textColor, .secondaryLabel)
        XCTAssertEqual(badge.backgroundColor, .secondarySystemFill)
        XCTAssertEqual(badge.text, "Long localized message with multiple words")
        let window = UIWindow(frame: .init(x: 0, y: 0, width: 320, height: 568))
        let host = UIViewController()
        window.rootViewController = host
        host.view.addSubview(label)
        host.view.addSubview(badge)
        window.isHidden = false
        defer { window.isHidden = true }
        if #available(iOS 17.0, *) {
            host.traitOverrides.preferredContentSizeCategory = .large
            window.layoutIfNeeded()
            let initial = [label.font.pointSize, badge.font.pointSize]
            host.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
            window.layoutIfNeeded()
            XCTAssertGreaterThan(label.font.pointSize, initial[0])
            XCTAssertGreaterThan(badge.font.pointSize, initial[1])
        }
    }
}
#endif
