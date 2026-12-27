#if canImport(UIKit) && canImport(SwiftUI)
import XCTest
import SwiftUI
import SXXWElementsSwiftUI

/// Compile the public call sites without a theme. Factories must wait for
/// mounting, where SwiftUI can supply the nearest scope.
final class SwiftUIThemeInheritanceTests: XCTestCase {
    @MainActor func testInputAndSelectionWrappersAllowOmittedTheme() throws {
        let text = Binding.constant("12")
        let options = [SXXWElementOption(1, title: "First")]
        let selection = Binding<Int?>.constant(1)
        let month = try SXXWCivilDate(key: "2026-12-01")
        _ = SXXWButtonView("Save") {}
        _ = SXXWIconButtonView(image: UIImage(), accessibleName: "Save") {}
        _ = SXXWInputView(text: text)
        _ = SXXWSearchInputView(text: text, accessibleName: "Search")
        _ = SXXWSecureInputView(text: text, isVisible: .constant(false), visibilityAccessibleName: "Show")
        _ = SXXWNumberInputView(text: text)
        _ = SXXWInputPairView(first: text, second: text)
        _ = SXXWCheckboxView("Check", value: .constant(true))
        _ = SXXWMixedCheckboxView("Mixed", value: .constant(.mixed))
        _ = SXXWSwitchView(value: .constant(false), accessibleName: "Enabled")
        _ = SXXWSegmentedView(options: options, value: selection)
        _ = SXXWRadioView("Radio", isSelected: true) {}
        _ = SXXWRadioGroupView(options: options, value: selection)
        _ = SXXWSliderView(value: .constant(0.5), accessibleName: "Value")
        _ = SXXWDateCalendarView(value: .constant(nil), initialMonth: month, confirmTitle: "OK", cancelTitle: "Cancel")
        _ = SXXWDateRangeCalendarView(value: .constant(nil), initialMonth: month, confirmTitle: "OK", cancelTitle: "Cancel")
        _ = SXXWDatePickerView(value: .constant(nil), initialMonth: month, placeholder: "Date", confirmTitle: "OK", cancelTitle: "Cancel")
        _ = SXXWDateRangePickerView(value: .constant(nil), initialMonth: month, placeholder: "Dates", confirmTitle: "OK", cancelTitle: "Cancel")
        _ = SXXWMonthGridView(page: .init(month: month, firstWeekday: 1,
            weekdayLabels: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"],
            days: (1...31).map { .init(title: String($0), accessibilityLabel: String($0)) }, selectedDay: nil))
        #if os(iOS)
        _ = SXXWTableView(sections: [], emptyText: "No options")
        #endif
    }

    @MainActor func testContainersAndContentFactoriesWaitForMounting() {
        var creations = 0
        func content() -> UIView { creations += 1; return UIView() }
        let options = [SXXWElementOption(1, title: "First")]
        _ = SXXWThemeScope { SXXWBadgeView("New") }
        _ = SXXWThemedController(make: { theme in
            creations += 1
            return SXXWThemeViewController(theme: theme)
        })
        _ = SXXWUIKitElement(make: { theme in
            creations += 1
            return SXXWBadge("Native", theme: theme)
        })
        _ = SXXWThemedController(make: { SXXWThemeViewController() })
        _ = SXXWUIKitElement(make: { SXXWBadge("Native") })
        _ = SXXWDividerView()
        _ = SXXWCardView(makeContent: content)
        _ = SXXWProgressView(accessibleName: "Loading")
        _ = SXXWValueProgressView(accessibleName: "Loading")
        _ = SXXWCountBadgeView(accessibleName: "Unread")
        _ = SXXWStateElementView(title: "Empty")
        _ = SXXWSkeletonBlockView()
        _ = SXXWSkeletonContentView(isLoading: true, makePlaceholder: content, makeContent: content)
        _ = SXXWOverlayView {}
        _ = SXXWLayerStackView(makeLayers: { _ in creations += 1 })
        _ = SXXWAppBarView(title: "Page")
        _ = SXXWTabBarView(options: options, value: .constant(1))
        _ = SXXWLiquidGlassTabBarView(tabs: [.init(icon: UIImage(), label: "First")], selectedIndex: .constant(0))
        _ = SXXWMainTabView(tabs: [.init(id: 1, title: "First")], selection: .constant(1)) { _ in Text("First") }
        _ = SXXWMenuView("Menu", options: options) { _ in }
        _ = SXXWPopupButtonView<Void, UIView>("Popup", makeContent: content, onResult: { _ in })
        _ = SXXWTooltipView("Info", text: "Details", accessibleName: "Info")
        _ = SXXWModalHost<Void>(isPresented: .constant(true), make: { theme, result in
            SXXWDialogController(title: "Dialog", content: content(), theme: theme, onResult: result)
        }, onResult: { _ in })
        XCTAssertEqual(creations, 0)
    }
}
#endif
