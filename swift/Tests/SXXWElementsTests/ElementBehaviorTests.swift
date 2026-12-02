#if canImport(UIKit)
import XCTest
import SwiftUI
@testable import SXXWElementsUIKit
@testable import SXXWElementsSwiftUI

private final class HoverBeganRecognizer: UIHoverGestureRecognizer {
    override var state: UIGestureRecognizer.State { get { .began } set {} }
}

final class ElementBehaviorTests: XCTestCase {
    @MainActor func testMenuTriggerUsesInputRecipeTrailingIconAndEffectiveDisabledState() throws {
        let theme = SXXWUIKitTheme(), button = try SXXWMenuButton("Choose",options: [SXXWElementOption(1,title: "One")],theme: theme)
        for mode in [SXXWThemeMode.light,.dark] {
            try theme.controller.setMode(mode); button.elementMotion.finishAll()
            let resolved = theme.resolve(for: button.traitCollection)
            XCTAssertEqual(button.visualBackgroundColor,resolved.componentColor(.inputFill))
            XCTAssertEqual(button.visualBorderWidth,1); XCTAssertEqual(button.visualBorderColor,try resolved.semanticColor("border.primary"))
            XCTAssertEqual(button.visualCornerRadius,try resolved.radius("menu"))
            XCTAssertEqual(button.titleLabel.font,resolved.font(.bodyMedium)); XCTAssertNotNil(button.trailingImage)
            button.frame = CGRect(origin: .zero,size: button.intrinsicContentSize); button.layoutIfNeeded()
            XCTAssertGreaterThanOrEqual(button.bounds.height,44)
            XCTAssertTrue(button.isInteractionAvailable); XCTAssertFalse(button.accessibilityTraits.contains(.notEnabled))
        }
        try button.setOptions([SXXWElementOption(1,title: "Disabled",isEnabled: false)]); button.elementMotion.finishAll()
        XCTAssertFalse(button.isInteractionAvailable); XCTAssertFalse(button.canBecomeFocused)
        XCTAssertTrue(button.accessibilityTraits.contains(.notEnabled)); XCTAssertFalse(button.accessibilityActivate())
        XCTAssertEqual(button.titleLabel.textColor,theme.resolve(for: button.traitCollection).color(.contentDisabled))
        try button.setOptions([]); XCTAssertFalse(button.isInteractionAvailable)
        try button.setOptions([SXXWElementOption(1,title: "One")]); XCTAssertTrue(button.isInteractionAvailable)
        button.isEnabled = false; XCTAssertFalse(button.isInteractionAvailable)
        try button.setOptions([SXXWElementOption(2,title: "Two")]); XCTAssertFalse(button.isInteractionAvailable)
    }
    @MainActor func testReferenceIconCardAndSegmentHoverRecipesUseExistingRoles() throws {
        let theme = SXXWUIKitTheme(configuration: .init(mode: .dark))
        let icon = try SXXWIconButton(image: UIImage(systemName: "star")!,accessibleName: "Favorite",theme: theme)
        XCTAssertEqual(icon.titleLabel.textColor,theme.resolve(for: icon.traitCollection).color(.contentPrimary))
        let card = SXXWCard(content: UILabel(),theme: theme)
        XCTAssertFalse(card.showsBorder); XCTAssertEqual(card.layer.borderWidth,0)
        card.showsBorder = true; XCTAssertEqual(card.layer.borderWidth,1)
        for variant in [SXXWSegmentedVariant.brand,.neutral,.ghost] {
            let segmented = try SXXWSegmented(options: [SXXWElementOption(1,title: "One"),SXXWElementOption(2,title: "Two")],value: 1,variant: variant,theme: theme)
            let t = theme.resolve(for: segmented.traitCollection), track = try XCTUnwrap(segmented.subviews.first)
            XCTAssertEqual(UIColor(cgColor: track.layer.borderColor!),variant == .ghost ? .clear : t.componentColor(.segmentedOutline))
            let item = segmented.buttons[1]
            item.perform(NSSelectorFromString("hoverChanged:"),with: HoverBeganRecognizer())
            item.elementMotion.finishAll()
            XCTAssertTrue(item.isHovered)
            XCTAssertEqual(item.titleLabel.textColor,t.componentColor(variant == .ghost ? .segmentedGhostHoverForeground : .segmentedHoverForeground))
            XCTAssertEqual(item.visualBackgroundColor,t.componentColor(.segmentedHoverBackground))
            segmented.isEnabled = false; item.elementMotion.finishAll()
            XCTAssertEqual(item.titleLabel.textColor,t.componentColor(.segmentedDisabled))
        }
    }
    @MainActor func testDisabledAndLoadingActionsNeverFire() {
        let button = SXXWButton("Save", theme: SXXWUIKitTheme())
        var count = 0; button.onPress = { count += 1 }
        button.isEnabled = false; button.activate(); XCTAssertEqual(count, 0)
        button.isEnabled = true; button.isLoading = true; button.activate(); XCTAssertEqual(count, 0)
        button.isLoading = false; button.activate(); XCTAssertEqual(count, 1)
    }
    @MainActor func testFiveButtonVisualSizesRemainIndependentOfHitRegion() {
        let theme = SXXWUIKitTheme()
        for size in SXXWElementSize.allCases {
            let button = SXXWButton("Go", image: UIImage(systemName: "plus"), size: size, theme: theme)
            let dimensions = SXXWButtonDimensions.recipe(size)
            let ideal = button.intrinsicContentSize
            button.frame = CGRect(origin: .zero, size: ideal); button.layoutIfNeeded()
            XCTAssertGreaterThanOrEqual(ideal.height, 44)
            XCTAssertEqual(button.visualFrame.height, dimensions.height, accuracy: 0.5)
            XCTAssertEqual(button.titleLabel.font.pointSize, dimensions.fontSize, accuracy: 0.5)
        }
    }
    @MainActor func testBadgeRoleFillRemainsVisibleInsidePillBounds() throws {
        let theme = SXXWUIKitTheme()
        for mode in [SXXWThemeMode.light, .dark] {
            try theme.controller.setMode(mode)
            for kind in [SXXWBadgeKind.info, .success, .warning, .error] {
                let badge = SXXWBadge("Badge", kind: kind, theme: theme)
                badge.frame = CGRect(x: 0, y: 0, width: 80, height: 28); badge.layoutIfNeeded()
                XCTAssertLessThanOrEqual(badge.layer.cornerRadius, min(badge.bounds.width, badge.bounds.height) / 2, "A full-pill token must fit the native compositing bounds")
                var bytes = [UInt8](repeating: 0, count: 80 * 28 * 4)
                bytes.withUnsafeMutableBytes { storage in
                    let context = CGContext(data: storage.baseAddress, width: 80, height: 28, bitsPerComponent: 8, bytesPerRow: 80 * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                    badge.layer.render(in: context)
                }
                XCTAssertGreaterThan(bytes[(14 * 80 + 4) * 4 + 3], 10, "The role fill must be visible inside the leading pill edge, away from text")
            }
        }
    }
    @MainActor func testUnspecifiedButtonSizeInheritsThemeAndExplicit48UsesHeadingWeight() throws {
        let theme = SXXWUIKitTheme()
        let button = SXXWButton("Default", theme: theme)
        XCTAssertNil(button.size)
        XCTAssertEqual(button.titleLabel.font, theme.resolve(for: button.traitCollection).font(.labelLarge))
        let overrides = try SXXWThemeOverrides(scalars: ["control.height": 64, "radius.button": 9, "spacing.base": 24.5, "font.size.s14": 18])
        try theme.controller.update(.init(light: overrides, dark: overrides))
        button.frame = CGRect(origin: .zero, size: button.intrinsicContentSize); button.layoutIfNeeded()
        XCTAssertEqual(button.visualFrame.height, 64, accuracy: 0.5)
        XCTAssertEqual(button.visualCornerRadius, 9)
        XCTAssertEqual(button.titleLabel.font.pointSize, 18, accuracy: 0.5)
        let large = SXXWButton("Explicit", size: .extraLarge, theme: theme)
        XCTAssertEqual(large.titleLabel.font, theme.resolve(for: large.traitCollection).font(.titleMedium))
    }
    @MainActor func testInactiveOutlinedAndTextRetainTransparentBackgroundAndName() {
        for variant in [SXXWButtonVariant.outlined, .text] {
            let button = SXXWButton("Save", variant: variant, theme: SXXWUIKitTheme())
            let originalSize = button.intrinsicContentSize
            button.isEnabled = false
            XCTAssertEqual(button.visualBackgroundColor?.cgColor.alpha, 0)
            button.isEnabled = true; button.isLoading = true
            XCTAssertEqual(button.visualBackgroundColor?.cgColor.alpha, 0)
            XCTAssertEqual(button.accessibilityLabel, "Save")
            XCTAssertEqual(button.intrinsicContentSize, originalSize)
        }
    }
    @MainActor func testExplicitStylesSurviveThemeChanges() throws {
        let theme = SXXWUIKitTheme()
        let button = SXXWButton("Styled", theme: theme)
        button.fillColor = .magenta; button.foregroundColor = .cyan; button.cornerRadius = 3
        button.configureStyle = { control, _ in control.titleLabel.font = .systemFont(ofSize: 19) }
        let input = SXXWInput(theme: theme)
        input.configureStyle = { control, _ in control.inputContainer.layer.cornerRadius = 11; control.textField.textColor = .purple }
        let card = SXXWCard(content: UILabel(), theme: theme)
        card.configureStyle = { control, _ in control.backgroundColor = .orange; control.layer.cornerRadius = 7 }
        try theme.controller.setMode(.dark)
        XCTAssertEqual(button.visualBackgroundColor, .magenta); XCTAssertEqual(button.titleLabel.textColor, .cyan); XCTAssertEqual(button.titleLabel.font.pointSize, 19)
        XCTAssertEqual(input.inputContainer.layer.cornerRadius, 11); XCTAssertEqual(input.textField.textColor, .purple)
        XCTAssertEqual(card.backgroundColor, .orange); XCTAssertEqual(card.layer.cornerRadius, 7)
    }
    @MainActor func testButtonSizeConsumesExistingFontAndSpacingOverrides() throws {
        let theme = SXXWUIKitTheme()
        let button = SXXWButton("Go", size: .extraSmall, theme: theme)
        let before = button.intrinsicContentSize
        let overrides = try SXXWThemeOverrides(scalars: ["font.size.s12": 18, "spacing.s8": 20])
        try theme.controller.update(.init(light: overrides, dark: overrides))
        XCTAssertEqual(button.titleLabel.font.pointSize, 18, accuracy: 0.5)
        XCTAssertGreaterThan(button.intrinsicContentSize.width, before.width)
        XCTAssertGreaterThanOrEqual(button.intrinsicContentSize.height, 44)
    }
    @MainActor func testControlledSelectionDoesNotCommitOrEmitOnProgrammaticSync() throws {
        let theme = SXXWUIKitTheme()
        let toggle = SXXWSwitch(accessibleName: "Toggle", theme: theme)
        var requested: [Bool] = []; toggle.onValueChanged = { requested.append($0) }
        toggle.value = true; XCTAssertTrue(requested.isEmpty)
        toggle.activate(); XCTAssertEqual(requested, [false]); XCTAssertTrue(toggle.value)
        toggle.isEnabled = false; toggle.activate(); XCTAssertEqual(requested.count, 1)
        let check = SXXWCheckbox(label: "Select", theme: theme)
        check.onValueChanged = { requested.append($0) }; check.value = true; check.isEnabled = false; check.activate(); XCTAssertEqual(requested.count, 1)
    }
    @MainActor func testSelectionValuesReselectDuplicatesDisabledAndEmpty() throws {
        enum Value: Hashable { case one, two, unknown }
        let theme = SXXWUIKitTheme()
        let options: [SXXWElementOption<Value>] = [.init(.one, title: "One"), .init(.two, title: "Two", isEnabled: false)]
        let segmented = try SXXWSegmented(options: options, value: .unknown, theme: theme)
        let expectedFont = try theme.resolve(for: segmented.traitCollection, local: SXXWThemeOverrides(scalars: ["typography.labelMedium.weight": 500])).font(.labelMedium)
        XCTAssertEqual(segmented.buttons.first?.titleLabel.font, expectedFont)
        var changed: [Value] = [], reselected: [Value] = []
        segmented.onValueChanged = { changed.append($0) }; segmented.onReselect = { reselected.append($0) }
        segmented.activate(.two); XCTAssertTrue(changed.isEmpty)
        segmented.activate(.one); XCTAssertEqual(changed, [.one]); XCTAssertEqual(segmented.value, .unknown)
        segmented.value = .one; segmented.activate(.one); XCTAssertEqual(reselected, [.one])
        let identity = segmented.buttons.first
        try segmented.setOptions(options); XCTAssertTrue(segmented.buttons.first === identity)
        XCTAssertThrowsError(try segmented.setOptions([options[0], options[0]]))
        try segmented.setOptions([]); XCTAssertTrue(segmented.isHidden)
        XCTAssertThrowsError(try SXXWTabBar(options: [options[0], options[0]], value: .one, theme: theme))
        XCTAssertThrowsError(try SXXWMenu(options: [options[0], options[0]], theme: theme))
    }
    @MainActor func testInputExternalSyncClearAndReadOnlyEvents() {
        let input = SXXWInput(text: "中文输入123", theme: SXXWUIKitTheme())
        var changes: [String] = [], clears = 0
        input.onTextChanged = { changes.append($0) }; input.onClear = { clears += 1 }
        XCTAssertTrue(input.setText("新的值")); XCTAssertTrue(changes.isEmpty)
        input.isReadOnly = true; input.clear(); XCTAssertEqual(input.text, "新的值"); XCTAssertEqual(clears, 0)
        input.isReadOnly = false; input.clear(); input.clear()
        XCTAssertEqual(changes, [""]); XCTAssertEqual(clears, 1)
        input.setText("Disabled"); input.isEnabled = false; input.clear(); XCTAssertEqual(input.text, "Disabled")
    }
    @MainActor func testInputEmptyAffixStacksDoNotCenterTheEditingRegion() async throws {
        let input = SXXWInput(text: "中文输入", theme: SXXWUIKitTheme())
        let window = mount(input)
        input.layoutIfNeeded()
        let field = input.convert(input.textField.bounds, from: input.textField)
        XCTAssertEqual(field.minX, 12, accuracy: 1)
        XCTAssertGreaterThan(field.width, 280)
        let prefix = UILabel(); prefix.text = "+"
        let suffix = UILabel(); suffix.text = "kg"
        input.leadingView.addArrangedSubview(prefix); input.trailingView.addArrangedSubview(suffix)
        try await Task.sleep(nanoseconds: 50_000_000)
        input.setNeedsLayout(); input.layoutIfNeeded()
        let withAffixes = input.convert(input.textField.bounds, from: input.textField)
        XCTAssertGreaterThan(withAffixes.minX, 12)
        XCTAssertGreaterThan(withAffixes.width, 200)
        XCTAssertFalse(input.leadingView.isHidden); XCTAssertFalse(input.trailingView.isHidden)
        input.leadingView.removeArrangedSubview(prefix); prefix.removeFromSuperview()
        input.trailingView.removeArrangedSubview(suffix); suffix.removeFromSuperview()
        try await Task.sleep(nanoseconds: 50_000_000)
        input.setNeedsLayout(); input.layoutIfNeeded()
        XCTAssertEqual(input.convert(input.textField.bounds, from: input.textField).minX, 12, accuracy: 1)
        input.showsClearButton = true
        XCTAssertTrue(input.clearButton.isHidden)
        input.textField.becomeFirstResponder()
        XCTAssertFalse(input.clearButton.isHidden)
        input.isReadOnly = true; XCTAssertTrue(input.clearButton.isHidden)
        input.isReadOnly = false; XCTAssertFalse(input.clearButton.isHidden)
        try await Task.sleep(nanoseconds: 50_000_000)
        input.setNeedsLayout(); input.layoutIfNeeded()
        let clear = input.convert(input.clearButton.bounds, from: input.clearButton)
        XCTAssertEqual(clear.maxX, 338, accuracy: 1)
        XCTAssertLessThanOrEqual(clear.width, 45)
        input.textField.resignFirstResponder(); XCTAssertTrue(input.clearButton.isHidden)
        window.isHidden = true
    }
    @MainActor func testInputFocusErrorAndAppearanceRoles() {
        let theme = SXXWUIKitTheme(configuration: .init(mode: .dark))
        let input = SXXWInput(theme: theme); let window = mount(input)
        input.refreshTheme()
        var resolved = theme.resolve(for: input.traitCollection)
        XCTAssertEqual(input.inputContainer.layer.borderWidth, 1)
        XCTAssertEqual(input.inputContainer.layer.borderColor, resolved.color(.borderPrimary).cgColor)
        XCTAssertEqual(input.inputContainer.layer.cornerRadius, 8)
        input.textField.becomeFirstResponder(); input.refreshTheme(); input.elementMotion.finishAll()
        XCTAssertEqual(input.inputContainer.layer.borderColor, resolved.color(.contentFaint).cgColor)
        input.error = "Invalid"; input.elementMotion.finishAll(); XCTAssertEqual(input.inputContainer.layer.borderColor, resolved.color(.downNegative).cgColor)
        input.error = nil
        try! theme.controller.setMode(.light); input.refreshTheme(); input.elementMotion.finishAll(); resolved = theme.resolve(for: input.traitCollection)
        XCTAssertEqual(input.inputContainer.layer.cornerRadius, 4)
        XCTAssertEqual(input.inputContainer.layer.borderColor, resolved.color(.contentValue).cgColor)
        input.textField.resignFirstResponder(); input.refreshTheme(); input.elementMotion.finishAll(); XCTAssertEqual(UIColor(cgColor: input.inputContainer.layer.borderColor!).cgColor.alpha, 0)
        window.isHidden = true
    }
    @MainActor func testSecureInputVisibilityAndReadOnlyPreserveValueSelectionAndFocus() async throws {
        let input = SXXWSecureInput(text: "中文安全123", visibilityAccessibleName: "Visibility", theme: SXXWUIKitTheme())
        let window = mount(input)
        input.textField.becomeFirstResponder()
        let start = input.textField.position(from: input.textField.beginningOfDocument, offset: 1)!
        let end = input.textField.position(from: input.textField.beginningOfDocument, offset: 4)!
        input.textField.selectedTextRange = input.textField.textRange(from: start, to: end)
        let range = input.selectedOffsets; var changes = 0; input.onTextChanged = { _ in changes += 1 }
        XCTAssertTrue(input.setSecure(false)); XCTAssertEqual(input.text, "中文安全123"); XCTAssertEqual(input.selectedOffsets, range)
        XCTAssertTrue(input.textField.isFirstResponder); XCTAssertEqual(changes, 0)
        input.isReadOnly = true; input.visibilityButton.activate(); XCTAssertFalse(input.textField.isSecureTextEntry); XCTAssertFalse(input.visibilityButton.isEnabled)
        window.isHidden = true
    }
    @MainActor func testMarkedTextSurvivesThemeAndExternalSyncIsDeferred() async throws {
        let theme = SXXWUIKitTheme(); let input = SXXWInput(text: "", theme: theme); let window = mount(input)
        input.textField.becomeFirstResponder(); input.textField.setMarkedText("中文", selectedRange: NSRange(location: 2, length: 0))
        XCTAssertNotNil(input.textField.markedTextRange)
        let before = input.text
        XCTAssertFalse(input.setText("外部值")); XCTAssertEqual(input.text, before)
        try theme.controller.setMode(.dark); XCTAssertNotNil(input.textField.markedTextRange); XCTAssertEqual(input.text, before)
        XCTAssertFalse(input.setSecure(true)); XCTAssertEqual(input.text, before)
        input.textField.unmarkText(); XCTAssertTrue(input.setText("外部值")); XCTAssertEqual(input.text, "外部值")
        window.isHidden = true
    }
    @MainActor func testSkeletonRetainsContentAndRestoresItsOriginalInteractionFlags() {
        let content = SXXWInput(text: "Retained", theme: SXXWUIKitTheme())
        let skeleton = SXXWSkeletonView(isLoading: false, skeleton: UIView(), content: content, theme: content.theme)
        skeleton.isLoading = true
        XCTAssertTrue(skeleton.content === content); XCTAssertFalse(content.isUserInteractionEnabled); XCTAssertTrue(content.accessibilityElementsHidden)
        skeleton.isLoading = false
        XCTAssertTrue(skeleton.content === content); XCTAssertTrue(content.isUserInteractionEnabled); XCTAssertFalse(content.accessibilityElementsHidden); XCTAssertEqual(content.text, "Retained")
        content.isUserInteractionEnabled = false; skeleton.isLoading = true; skeleton.isLoading = false
        XCTAssertFalse(content.isUserInteractionEnabled)
    }
    @MainActor func testSkeletonRepeatedStateAssignmentsPreserveHostInteractionFlags() {
        let content = UIView(), placeholder = UIView()
        let skeleton = SXXWSkeletonView(isLoading: false, skeleton: placeholder, content: content, theme: SXXWUIKitTheme())
        XCTAssertTrue(content.superview === skeleton)
        content.isUserInteractionEnabled = false; content.accessibilityElementsHidden = true
        skeleton.isLoading = false
        XCTAssertFalse(content.isUserInteractionEnabled); XCTAssertTrue(content.accessibilityElementsHidden)
        skeleton.isLoading = true; skeleton.isLoading = true
        XCTAssertFalse(content.isUserInteractionEnabled); XCTAssertTrue(content.accessibilityElementsHidden)
        skeleton.isLoading = false; skeleton.isLoading = false
        XCTAssertTrue(content.superview === skeleton)
        XCTAssertFalse(content.isUserInteractionEnabled); XCTAssertTrue(content.accessibilityElementsHidden)
    }
    @MainActor func testResultOnceAndHostCloseRequestOwnership() {
        var events: [String] = []
        let dialog = SXXWDialogController<String>(title: "Dialog", content: UIView(), theme: SXXWUIKitTheme()) {
            switch $0 { case .value(let value): events.append(value); case .cancelled(let reason): events.append(String(describing: reason)) }
        }
        var requests = 0; dialog.onCloseRequested = { _ in requests += 1 }
        dialog.requestClose(.cancelButton); XCTAssertEqual(requests, 1); XCTAssertFalse(dialog.isFinishing); XCTAssertTrue(events.isEmpty)
        dialog.finish(.value("Accepted"), animated: false); dialog.cancel(.backdrop); dialog.finish(.value("Late"))
        XCTAssertEqual(events, ["Accepted"])
    }
    @MainActor func testOverlayReportsWithoutRemovingItselfAndMenuNeedsAnAnchor() throws {
        let theme = SXXWUIKitTheme(); let overlay = SXXWOverlay(theme: theme); let parent = UIView(); parent.addSubview(overlay)
        var taps = 0; overlay.onBackgroundPress = { taps += 1 }; overlay.activate(); XCTAssertEqual(taps, 1); XCTAssertTrue(overlay.superview === parent)
        let menu = try SXXWMenu(options: [SXXWElementOption(1, title: "One")], theme: theme)
        XCTAssertNil(menu.present(from: UIViewController(), anchor: UIView()))
    }
    @MainActor func testElementReleasesItsThemeObservation() {
        let theme = SXXWUIKitTheme(); weak var released: SXXWInput?
        autoreleasepool { let input = SXXWInput(theme: theme); released = input }
        XCTAssertNil(released)
    }
    @MainActor private func mount(_ view: UIView) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let controller = UIViewController(); controller.view.addSubview(view); view.frame = CGRect(x: 20, y: 100, width: 350, height: 100)
        window.rootViewController = controller; window.makeKeyAndVisible(); controller.view.layoutIfNeeded()
        return window
    }
}
#endif
