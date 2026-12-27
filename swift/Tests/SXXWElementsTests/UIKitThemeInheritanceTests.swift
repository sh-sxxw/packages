#if canImport(UIKit)
import XCTest
import UIKit
@testable import SXXWElementsUIKit

final class UIKitThemeInheritanceTests: XCTestCase {
    @MainActor private func makeTheme(_ brand: String, radius: Double) throws -> SXXWUIKitTheme {
        let palette = try SXXWThemeOverrides.empty
            .withColor(.brandDefault, SXXWColor(hex: brand))
            .withScalar("radius.button", radius)
            .withScalar("radius.card", radius)
            .withScalar("typography.labelLarge.size", radius + 8)
        return SXXWUIKitTheme(configuration: .init(light: palette, dark: palette))
    }

    @MainActor func testWindowAppliesBeforeAndAfterMountAndPreservesEditor() throws {
        let blue = try makeTheme("#185CD8", radius: 8)
        let green = try makeTheme("#067754", radius: 14)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        window.sxxwTheme = blue
        let page = SXXWThemeViewController()
        let save = SXXWButton("Save")
        save.prefersReducedMotion = true
        let input = SXXWInput(text: "draft")
        let stack = UIStackView(arrangedSubviews: [input, save])
        page.view.addSubview(stack)
        window.rootViewController = UINavigationController(rootViewController: page)
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        XCTAssertTrue(page.theme === blue)
        XCTAssertTrue(save.theme === blue)
        XCTAssertTrue(input.theme === blue && input.clearButton.theme === blue)
        XCTAssertEqual(save.visualCornerRadius, 8)
        let font = try XCTUnwrap(save.titleLabel.font)
        input.textField.selectedTextRange = input.textField.textRange(
            from: input.textField.beginningOfDocument, to: input.textField.endOfDocument)
        var events = 0
        input.onTextChanged = { _ in events += 1 }
        try blue.controller.update(green.controller.configuration.withMode(.dark))
        XCTAssertEqual(save.visualCornerRadius, 14)
        XCTAssertGreaterThan(save.titleLabel.font.pointSize, font.pointSize)
        XCTAssertEqual(page.view.tintColor, save.visualBackgroundColor)
        XCTAssertEqual(input.text, "draft")
        XCTAssertEqual(input.textField.text(in: try XCTUnwrap(input.textField.selectedTextRange)), "draft")
        XCTAssertEqual(events, 0)
        let next = SXXWThemeViewController()
        page.navigationController?.pushViewController(next, animated: false)
        window.layoutIfNeeded()
        XCTAssertTrue(next.theme === blue)
        XCTAssertEqual(next.overrideUserInterfaceStyle, .dark)
        let late = SXXWMonthGrid()
        next.view.addSubview(late)
        XCTAssertTrue(late.theme === blue)
        window.sxxwTheme = green
        XCTAssertTrue(next.theme === green && late.theme === green)
        page.navigationController?.popViewController(animated: false)
        window.layoutIfNeeded()
        XCTAssertTrue(page.theme === green && save.theme === green)
        XCTAssertEqual(input.text, "draft")
    }

    @MainActor func testNearestScopeExplicitPriorityAndRemoval() throws {
        let outer = try makeTheme("#185CD8", radius: 8)
        let local = try makeTheme("#067754", radius: 14)
        let preview = try makeTheme("#7626A9", radius: 10)
        let root = UIView()
        let content = UIView()
        let card = SXXWCard(content: content)
        let action = SXXWButton("Save")
        let fixed = SXXWButton("Preview", theme: preview)
        content.addSubview(action)
        content.addSubview(fixed)
        root.addSubview(card)
        root.sxxwTheme = outer
        XCTAssertTrue(action.theme === outer && card.theme === outer)
        XCTAssertTrue(fixed.theme === preview)
        content.sxxwTheme = local
        XCTAssertTrue(action.theme === local && fixed.theme === preview)
        action.setTheme(local) // even when the identity is unchanged, this pins the override
        content.sxxwTheme = nil
        XCTAssertTrue(action.theme === local)
        action.inheritTheme()
        XCTAssertTrue(action.theme === outer)
        card.setTheme(preview)
        XCTAssertTrue(action.theme === preview)
        card.inheritTheme()
        XCTAssertTrue(action.theme === outer)
        fixed.inheritTheme()
        XCTAssertTrue(fixed.theme === outer)
        root.sxxwTheme = nil
        XCTAssertFalse(card.theme === outer)
        XCTAssertTrue(action.theme === card.theme && fixed.theme === card.theme)
        XCTAssertFalse(SXXWButton("Other").theme === card.theme)
    }

    @MainActor func testSystemFactoriesAndMovingAnExistingSubtreeBetweenScopes() throws {
        let a = try makeTheme("#185CD8", radius: 8)
        let b = try makeTheme("#067754", radius: 14)
        let left = UIView(), right = UIView(), wrapper = UIView()
        let toggle = SXXWSystemElements.toggle()
        let card = SXXWSystemElements.card(content: toggle)
        let window = UIWindow(frame: UIScreen.main.bounds)
        let other = UIWindow(frame: UIScreen.main.bounds)
        window.sxxwTheme = a
        other.sxxwTheme = b
        window.addSubview(left)
        window.addSubview(right)
        right.sxxwTheme = b
        wrapper.addSubview(card)
        left.addSubview(wrapper)
        window.layoutIfNeeded()
        XCTAssertTrue(card.theme === a && toggle.sxxwTheme === a)
        toggle.isOn = true
        right.addSubview(wrapper)
        window.layoutIfNeeded()
        XCTAssertTrue(card.theme === b && toggle.sxxwTheme === b)
        XCTAssertEqual(card.layer.cornerRadius, 14)
        other.addSubview(wrapper)
        XCTAssertTrue(card.theme === b && toggle.sxxwTheme === b)
        XCTAssertTrue(toggle.isOn)
        left.addSubview(wrapper)
        window.layoutIfNeeded()
        XCTAssertTrue(card.theme === a)
        XCTAssertEqual(card.layer.cornerRadius, 8)
    }

    @MainActor func testPresentationOwnsInheritedContentButRespectsExplicitChildren() throws {
        let first = SXXWUIKitTheme()
        let second = SXXWUIKitTheme()
        let fixed = SXXWInput(theme: first)
        let popup = SXXWPopupController<Int>(content: fixed, theme: second) { _ in }
        popup.loadViewIfNeeded()
        XCTAssertTrue(fixed.theme === first)
        fixed.inheritTheme()
        XCTAssertTrue(fixed.theme === second)
        let input = SXXWSearchInput(text: "保持")
        let dialog = SXXWDialogController<Int>(title: "Test", content: input, theme: first) { _ in }
        dialog.loadViewIfNeeded()
        let action = dialog.addAction("Save") {}
        dialog.setTheme(second)
        XCTAssertTrue(input.theme === second && input.clearButton.theme === second)
        XCTAssertTrue(action.theme === second)
        XCTAssertEqual(input.text, "保持")
        fixed.setTheme(second)
        popup.setTheme(first)
        XCTAssertTrue(fixed.theme === second)
    }

    @MainActor func testUIKitInitializersAndOwnedChildrenFollowRootReplacement() throws {
        let options = [SXXWElementOption(1, title: "First")]
        let month = try SXXWCivilDate(key: "2026-12-01")
        let controls: [UIView] = [
            SXXWElementView(), SXXWElementControl(), SXXWLayers(), SXXWOverlay(),
            SXXWButton("Save"), try SXXWIconButton(image: UIImage(), accessibleName: "Save"),
            try SXXWMenuButton("Options", options: options), SXXWInput(), SXXWSearchInput(),
            SXXWSecureInput(visibilityAccessibleName: "Show"), SXXWNumberInput(), SXXWInputPair(),
            SXXWCheckbox(label: "Check"), SXXWSwitch(accessibleName: "Toggle"),
            try SXXWSegmented(options: options, value: 1), SXXWMixedCheckbox(label: "Check"),
            SXXWRadio(label: "Radio"), try SXXWRadioGroup(options: options, value: 1),
            try SXXWSlider(accessibleName: "Volume"), SXXWColorSwatch(), SXXWLoadingPill(),
            SXXWAppBar(title: "App"), try SXXWTabBar(options: options, value: 1),
            try SXXWLiquidGlassTabBar(tabs: [.init(icon: UIImage(), label: "Tab")], selectedIndex: 0),
            SXXWCard(content: SXXWBadge("New")), SXXWDivider(), SXXWStateView(title: "State"),
            SXXWEmpty(title: "Empty"), SXXWProgress(accessibleName: "Loading"), SXXWSkeleton(),
            SXXWSkeletonView(isLoading: true, skeleton: SXXWSkeleton(), content: SXXWButton("Done")),
            SXXWCountBadge(accessibleName: "Unread"), try SXXWValueProgress(accessibleName: "Value"),
            SXXWMonthGrid(), SXXWDateCalendar(date: nil, initialMonth: month, confirmTitle: "OK", cancelTitle: "Cancel"),
            SXXWDatePicker(value: nil, initialMonth: month, placeholder: "Date", confirmTitle: "OK", cancelTitle: "Cancel"),
            SXXWDateRangePicker(value: nil, initialMonth: month, placeholder: "Range", confirmTitle: "OK", cancelTitle: "Cancel"),
            SXXWPopupButton<Void>(title: "Open", content: UIView()), SXXWTooltip(title: "Info", text: "Tip", accessibleName: "Info")
        ]
        _ = try SXXWMenu(options: options)
        let root = UIView()
        controls.forEach { root.addSubview($0) }
        let pages: [SXXWThemeViewController] = [
            SXXWDialogController<Void>(title: "Dialog", content: SXXWInput()) { _ in },
            SXXWSheetController<Void>(title: "Sheet", content: SXXWInput()) { _ in },
            try SXXWChoiceSheetController(title: "Choice", options: options, cancelTitle: "Cancel") { _ in },
            SXXWPopupController<Void>(content: SXXWInput()) { _ in },
            SXXWDatePickerController(date: nil, initialMonth: month, confirmTitle: "OK", cancelTitle: "Cancel") { _ in },
            SXXWDateRangePickerController(range: nil, initialMonth: month, confirmTitle: "OK", cancelTitle: "Cancel") { _ in }
        ]
        pages.forEach { root.addSubview($0.view) }
        func check(_ view: UIView, _ theme: SXXWUIKitTheme) {
            if view is SXXWElementControl || view is SXXWElementView {
                XCTAssertTrue(view.sxxwTheme === theme, "Unexpected theme on \(type(of: view))")
            }
            for child in view.subviews { check(child, theme) }
        }
        for next in [SXXWUIKitTheme(), SXXWUIKitTheme()] {
            root.sxxwTheme = next
            for page in pages { XCTAssertTrue(page.theme === next) }
            check(root, next)
        }
    }

    @MainActor func testExternalActionsKeepTheirExplicitOverride() throws {
        let preview = SXXWUIKitTheme()
        let appBar = SXXWAppBar(title: "Title")
        let local = SXXWButton("Local", theme: preview)
        appBar.actions.addArrangedSubview(local)
        let dialog = SXXWDialogController<Void>(title: "Dialog", content: UIView()) { _ in }
        let action = dialog.addAction("Save") {}
        action.setTheme(preview)
        let main = SXXWUIKitTheme()
        dialog.setTheme(main)
        appBar.setTheme(main)
        try main.controller.setMode(.dark)
        XCTAssertTrue(local.theme === preview && action.theme === preview)
        local.inheritTheme()
        action.inheritTheme()
        XCTAssertTrue(local.theme === main && action.theme === main)
    }

    @MainActor func testControllerUsingAnElementAsRootPreservesBothScopes() throws {
        final class CardPage: SXXWThemeViewController {
            let card = SXXWCard(content: SXXWButton("Save"))
            override func loadView() { view = card }
        }

        let app = SXXWUIKitTheme(), preview = SXXWUIKitTheme()
        let page = CardPage()
        let button = try XCTUnwrap(page.card.content as? SXXWButton)
        page.card.setTheme(preview)
        page.loadViewIfNeeded()
        let window = UIWindow(frame: .init(x: 0, y: 0, width: 320, height: 640))
        window.addSubview(page.view)
        window.sxxwTheme = app
        XCTAssertTrue(page.theme === app)
        XCTAssertTrue(page.card.theme === preview && page.card.sxxwTheme === preview)
        XCTAssertTrue(button.theme === preview)
        page.card.inheritTheme()
        XCTAssertTrue(button.theme === app && page.card.theme === app)
        page.stopObservingTheme()
        page.setTheme(preview)
        try preview.controller.setMode(.dark)
        XCTAssertEqual(page.overrideUserInterfaceStyle, .dark)
        XCTAssertTrue(button.theme === preview && page.card.theme === preview)
    }

    @MainActor func testPopupFollowsItsAnchorAcrossIndependentTrees() {
        let a = SXXWUIKitTheme(), b = SXXWUIKitTheme(), c = SXXWUIKitTheme()
        let anchor = UIView(), row = UIView()
        row.addSubview(anchor)
        row.sxxwTheme = a
        let content = SXXWInput()
        let popup = SXXWPopupController<Int>(content: content) { _ in }
        popup.themeAnchor = anchor
        popup.loadViewIfNeeded()
        XCTAssertTrue(content.theme === a)
        anchor.sxxwTheme = b
        XCTAssertTrue(content.theme === b)
        row.sxxwTheme = c
        XCTAssertTrue(content.theme === b)
        anchor.sxxwTheme = nil
        XCTAssertTrue(content.theme === c)
        popup.setTheme(a)
        anchor.sxxwTheme = b
        XCTAssertTrue(content.theme === a)
        popup.inheritTheme()
        XCTAssertTrue(content.theme === b)
    }

    @MainActor func testPublicChildOverridesSurviveParentUpdates() throws {
        let parent = SXXWUIKitTheme(), child = SXXWUIKitTheme()
        let input = SXXWSecureInput(visibilityAccessibleName: "Show")
        input.clearButton.setTheme(child)
        input.visibilityButton.setTheme(child)
        input.setTheme(parent)
        try parent.controller.setMode(.dark)
        XCTAssertTrue(input.clearButton.theme === child)
        XCTAssertTrue(input.visibilityButton.theme === child)
        input.clearButton.inheritTheme()
        XCTAssertTrue(input.clearButton.theme === parent)
    }

    @MainActor func testRemovingContainerReleasesScopeAndSubscriptions() throws {
        let root = UIView()
        let child = SXXWButton("Save")
        weak var old: SXXWUIKitTheme?
        autoreleasepool {
            let theme = SXXWUIKitTheme()
            old = theme
            root.sxxwTheme = theme
            root.addSubview(child)
            XCTAssertTrue(child.theme === theme)
            child.removeFromSuperview()
            root.sxxwTheme = nil
        }
        XCTAssertNil(old)
    }
}
#endif
