#if canImport(UIKit)
import UIKit
import XCTest
import SXXWElementsUIKit

final class SystemElementsTests: XCTestCase {
    @MainActor func testHostPaletteAndCardStyleDoNotLeakBetweenApps() throws {
        let tint = UIColor { $0.userInterfaceStyle == .dark ? .cyan : .blue }
        let ink = UIColor { $0.userInterfaceStyle == .dark ? .black : .white }
        let base = try SXXWSystemTheme.configuration(tint: tint, onTint: ink,
                                                     style: .init(scalars: ["radius.card": 18]))
        let scope = SXXWUIKitTheme(configuration: base)
        let other = SXXWUIKitTheme(configuration: try SXXWSystemTheme.configuration(tint: .orange, onTint: .black))
        let toggle = SXXWSystemElements.toggle(theme: scope)
        let anotherToggle = SXXWSystemElements.toggle(theme: other)
        let card = SXXWSystemElements.card(content: toggle, theme: scope)
        XCTAssertTrue(card.theme === scope)
        XCTAssertEqual(card.layer.cornerRadius, 18)
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let resolved = scope.resolve(for: traits)
            XCTAssertEqual(toggle.onTintColor?.resolvedColor(with: traits), tint.resolvedColor(with: traits))
            XCTAssertEqual(anotherToggle.onTintColor?.resolvedColor(with: traits), .orange)
            XCTAssertEqual(resolved.componentColor(.datePickerEndpoint), resolved.color(.brandDefault))
            let expectedInk = try SXXWColor(hex: style == .dark ? "#000000" : "#ffffff")
            XCTAssertEqual(resolved.componentRGBA(.datePickerEndpointForeground), expectedInk)
            XCTAssertEqual(resolved.rgba(.brandDefaultInk), expectedInk)
        }
        toggle.isOn = true
        let edited = try base.light.withColor(.brandDefault, SXXWColor(hex: "#ff0000"))
            .withScalar("radius.card", 22)
        try scope.controller.update(base.withOverrides(edited, for: .light).withMode(.light))
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        XCTAssertEqual(toggle.onTintColor?.resolvedColor(with: dark), .red)
        XCTAssertTrue(toggle.isOn)
        XCTAssertEqual(card.layer.cornerRadius, 22)
        XCTAssertEqual(anotherToggle.onTintColor?.resolvedColor(with: dark), .orange)
        XCTAssertEqual(other.preferredUserInterfaceStyle, .unspecified)
    }

    #if os(iOS)
    @available(iOS 15.0, *)
    @MainActor func testListPageKeepsNavigationLocalAndPreservesHostItems() throws {
        let root = UIViewController()
        let nav = UINavigationController(rootViewController: root)
        nav.navigationBar.prefersLargeTitles = true
        let page = UIViewController()
        let search = UISearchController()
        let action = UIBarButtonItem(barButtonSystemItem: .add, target: nil, action: nil)
        page.title = "Places"
        page.navigationItem.prompt = "Loading"
        page.navigationItem.searchController = search
        page.navigationItem.rightBarButtonItem = action
        nav.pushViewController(page, animated: false)
        SXXWSystemElements.applyListPage(to: page)
        let item = page.navigationItem
        XCTAssertEqual(item.largeTitleDisplayMode, .never)
        XCTAssertEqual(item.backButtonDisplayMode, .minimal)
        XCTAssertEqual(item.title, "Places")
        XCTAssertEqual(item.prompt, "Loading")
        XCTAssertTrue(item.searchController === search)
        XCTAssertTrue(item.rightBarButtonItem === action)
        for slot in [item.standardAppearance, item.scrollEdgeAppearance,
                     item.compactAppearance, item.compactScrollEdgeAppearance] {
            let appearance = try XCTUnwrap(slot)
            XCTAssertNil(appearance.backgroundEffect)
            // UIKit may canonicalize transparent colors to nil when copying a bar appearance.
            XCTAssertNil(appearance.backgroundImage)
            XCTAssertEqual(appearance.backgroundColor?.cgColor.alpha ?? 0, 0)
            XCTAssertEqual(appearance.shadowColor?.cgColor.alpha ?? 0, 0)
        }
        nav.popViewController(animated: false)
        XCTAssertTrue(nav.navigationBar.prefersLargeTitles)
        XCTAssertNil(root.navigationItem.standardAppearance)
        XCTAssertEqual(page.view.backgroundColor, UIColor.systemGroupedBackground)
    }

    @available(iOS 14.0, *)
    @MainActor func testGroupedRowsAndCustomCardsKeepNativeLayout() {
        let table = SXXWSystemElements.groupedList(estimatedRowHeight: 78)
        XCTAssertEqual(table.style, .insetGrouped)
        XCTAssertEqual(table.backgroundColor, UIColor.systemGroupedBackground)
        XCTAssertEqual(table.separatorStyle, .singleLine)
        XCTAssertEqual(table.rowHeight, UITableView.automaticDimension)
        XCTAssertEqual(table.estimatedRowHeight, 78)
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        let row = SXXWSystemElements.listContent(for: cell)
        XCTAssertEqual(row.textProperties.numberOfLines, 0)
        XCTAssertEqual(row.secondaryTextProperties.numberOfLines, 0)
        XCTAssertEqual(row.secondaryTextProperties.color, UIColor.secondaryLabel)
        XCTAssertEqual(row.textProperties.font, cell.defaultContentConfiguration().textProperties.font)
        let cards = UITableView(frame: .zero, style: .plain)
        SXXWSystemElements.configureCardList(cards, estimatedRowHeight: 110)
        XCTAssertEqual(cards.style, .plain)
        XCTAssertEqual(cards.backgroundColor, .clear)
        XCTAssertEqual(cards.separatorStyle, .none)
        XCTAssertEqual(cards.estimatedRowHeight, 110)
    }
    #endif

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
