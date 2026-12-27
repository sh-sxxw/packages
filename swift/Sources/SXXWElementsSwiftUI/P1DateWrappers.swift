#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
import SXXWElementsUIKit
import SXXWThemeSwiftUI

/// Binding is written only by explicit confirmation; calendar clicks remain draft.
public struct SXXWDateCalendarView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: SXXWCivilDate?
    public var initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints
    public var confirmTitle: String,cancelTitle: String,weekdayLabels: [String]
    public var onCancel: (() -> Void)?
    public init(value: Binding<SXXWCivilDate?>,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),confirmTitle: String,cancelTitle: String,weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"],theme: SXXWUIKitTheme? = nil,onCancel: (() -> Void)? = nil) { precondition(weekdayLabels.count == 7); _value = value; self.initialMonth = initialMonth; self.constraints = constraints; self.confirmTitle = confirmTitle; self.cancelTitle = cancelTitle; self.weekdayLabels = weekdayLabels; self._theme = SXXWThemeSource(theme); self.onCancel = onCancel }
    public final class Coordinator { var parent: SXXWDateCalendarView; var initialMonth: SXXWCivilDate; init(_ parent: SXXWDateCalendarView) { self.parent = parent; initialMonth = parent.initialMonth } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWDateCalendar { SXXWDateCalendar(date: value,initialMonth: initialMonth,constraints: constraints,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme) }
    public func updateUIView(_ view: SXXWDateCalendar,context: Context) {
        let c = context.coordinator; c.parent = self; view.prefersReducedMotion = systemMotion || hostMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.setDate(value); view.setConstraints(constraints); view.isEnabled = enabled; view.weekdayLabels = weekdayLabels; view.confirmButton.title = confirmTitle; view.cancelButton.title = cancelTitle
        if c.initialMonth != initialMonth { c.initialMonth = initialMonth; view.setDisplayedMonth(initialMonth) }
        view.onDateConfirmed = { [weak c,weak view] date in guard let c else { return }; c.parent.value = date; view?.setDate(c.parent.value) }; view.onCancelled = { [weak c] in c?.parent.onCancel?() }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWDateCalendar,context: Context) -> CGSize? { CGSize(width: min(proposal.width ?? 268,268),height: uiView.intrinsicContentSize.height) }
    public static func dismantleUIView(_ view: SXXWDateCalendar,coordinator: Coordinator) { view.onDateConfirmed = nil; view.onCancelled = nil; view.onDraftChanged = nil }
}

public struct SXXWDateRangeCalendarView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: SXXWDateRange?
    public var initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints
    public var confirmTitle: String,cancelTitle: String,weekdayLabels: [String]
    public var onCancel: (() -> Void)?
    public init(value: Binding<SXXWDateRange?>,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),confirmTitle: String,cancelTitle: String,weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"],theme: SXXWUIKitTheme? = nil,onCancel: (() -> Void)? = nil) { precondition(weekdayLabels.count == 7); _value = value; self.initialMonth = initialMonth; self.constraints = constraints; self.confirmTitle = confirmTitle; self.cancelTitle = cancelTitle; self.weekdayLabels = weekdayLabels; self._theme = SXXWThemeSource(theme); self.onCancel = onCancel }
    public final class Coordinator { var parent: SXXWDateRangeCalendarView; var initialMonth: SXXWCivilDate; init(_ parent: SXXWDateRangeCalendarView) { self.parent = parent; initialMonth = parent.initialMonth } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWDateCalendar { SXXWDateCalendar(range: value,initialMonth: initialMonth,constraints: constraints,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme) }
    public func updateUIView(_ view: SXXWDateCalendar,context: Context) {
        let c = context.coordinator; c.parent = self; view.prefersReducedMotion = systemMotion || hostMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.setRange(value); view.setConstraints(constraints); view.isEnabled = enabled; view.weekdayLabels = weekdayLabels; view.confirmButton.title = confirmTitle; view.cancelButton.title = cancelTitle
        if c.initialMonth != initialMonth { c.initialMonth = initialMonth; view.setDisplayedMonth(initialMonth) }
        view.onRangeConfirmed = { [weak c,weak view] range in guard let c else { return }; c.parent.value = range; view?.setRange(c.parent.value) }; view.onCancelled = { [weak c] in c?.parent.onCancel?() }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWDateCalendar,context: Context) -> CGSize? { CGSize(width: min(proposal.width ?? 268,268),height: uiView.intrinsicContentSize.height) }
    public static func dismantleUIView(_ view: SXXWDateCalendar,coordinator: Coordinator) { view.onRangeConfirmed = nil; view.onCancelled = nil; view.onDraftChanged = nil }
}

public struct SXXWDatePickerView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: SXXWCivilDate?
    public var initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints
    public var placeholder: String,confirmTitle: String,cancelTitle: String,weekdayLabels: [String]
    public var onResult: ((SXXWPresentationResult<SXXWCivilDate>) -> Void)?
    public init(value: Binding<SXXWCivilDate?>,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),placeholder: String,confirmTitle: String,cancelTitle: String,weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"],theme: SXXWUIKitTheme? = nil,onResult: ((SXXWPresentationResult<SXXWCivilDate>) -> Void)? = nil) { precondition(weekdayLabels.count == 7); _value = value; self.initialMonth = initialMonth; self.constraints = constraints; self.placeholder = placeholder; self.confirmTitle = confirmTitle; self.cancelTitle = cancelTitle; self.weekdayLabels = weekdayLabels; self._theme = SXXWThemeSource(theme); self.onResult = onResult }
    public final class Coordinator { var parent: SXXWDatePickerView; init(_ parent: SXXWDatePickerView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWDatePicker { SXXWDatePicker(value: value,initialMonth: initialMonth,constraints: constraints,placeholder: placeholder,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme) }
    public func updateUIView(_ view: SXXWDatePicker,context: Context) {
        let c = context.coordinator; c.parent = self; view.prefersReducedMotion = systemMotion || hostMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.value = value; view.dateConstraints = constraints; view.initialMonth = initialMonth; view.isEnabled = enabled; view.placeholder = placeholder; view.confirmTitle = confirmTitle; view.cancelTitle = cancelTitle; view.weekdayLabels = weekdayLabels
        view.onValueChanged = { [weak c,weak view] next in guard let c else { return }; c.parent.value = next; view?.value = c.parent.value }; view.onResult = { [c] in c.parent.onResult?($0) }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWDatePicker,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWDatePicker,coordinator: Coordinator) { view.onValueChanged = nil; view.close(.hostRemoved) }
}

public struct SXXWDateRangePickerView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: SXXWDateRange?
    public var initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints
    public var placeholder: String,confirmTitle: String,cancelTitle: String,weekdayLabels: [String]
    public var onResult: ((SXXWPresentationResult<SXXWDateRange>) -> Void)?
    public init(value: Binding<SXXWDateRange?>,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),placeholder: String,confirmTitle: String,cancelTitle: String,weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"],theme: SXXWUIKitTheme? = nil,onResult: ((SXXWPresentationResult<SXXWDateRange>) -> Void)? = nil) { precondition(weekdayLabels.count == 7); _value = value; self.initialMonth = initialMonth; self.constraints = constraints; self.placeholder = placeholder; self.confirmTitle = confirmTitle; self.cancelTitle = cancelTitle; self.weekdayLabels = weekdayLabels; self._theme = SXXWThemeSource(theme); self.onResult = onResult }
    public final class Coordinator { var parent: SXXWDateRangePickerView; init(_ parent: SXXWDateRangePickerView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWDateRangePicker { SXXWDateRangePicker(value: value,initialMonth: initialMonth,constraints: constraints,placeholder: placeholder,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme) }
    public func updateUIView(_ view: SXXWDateRangePicker,context: Context) {
        let c = context.coordinator; c.parent = self; view.prefersReducedMotion = systemMotion || hostMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.value = value; view.dateConstraints = constraints; view.initialMonth = initialMonth; view.isEnabled = enabled; view.placeholder = placeholder; view.confirmTitle = confirmTitle; view.cancelTitle = cancelTitle; view.weekdayLabels = weekdayLabels
        view.onValueChanged = { [weak c,weak view] next in guard let c else { return }; c.parent.value = next; view?.value = c.parent.value }; view.onResult = { [c] in c.parent.onResult?($0) }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWDateRangePicker,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWDateRangePicker,coordinator: Coordinator) { view.onValueChanged = nil; view.close(.hostRemoved) }
}
#endif
