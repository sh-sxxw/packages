#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
import SXXWElementsUIKit
import SXXWThemeSwiftUI

public struct SXXWMixedCheckboxView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: SXXWCheckboxState
    public var label: String
    public var mixedAccessibleValue = "Mixed",checkedAccessibleValue = "Checked",uncheckedAccessibleValue = "Unchecked"
    public init(_ label: String,value: Binding<SXXWCheckboxState>,theme: SXXWUIKitTheme? = nil) { self.label = label; _value = value; self._theme = SXXWThemeSource(theme) }
    public final class Coordinator { var parent: SXXWMixedCheckboxView; init(_ parent: SXXWMixedCheckboxView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWMixedCheckbox { SXXWMixedCheckbox(value: value,label: label,theme: theme) }
    public func updateUIView(_ view: SXXWMixedCheckbox,context: Context) {
        context.coordinator.parent = self; view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion; view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight
        view.value = value; view.label = label; view.isEnabled = enabled; view.mixedAccessibleValue = mixedAccessibleValue; view.checkedAccessibleValue = checkedAccessibleValue; view.uncheckedAccessibleValue = uncheckedAccessibleValue
        let c = context.coordinator; view.onValueChanged = { [weak c] in c?.parent.value = $0 }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWMixedCheckbox,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWMixedCheckbox,coordinator: Coordinator) { view.onValueChanged = nil }
}

public struct SXXWRadioView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    public var label: String,isSelected: Bool,onSelect: () -> Void
    public init(_ label: String,isSelected: Bool,theme: SXXWUIKitTheme? = nil,onSelect: @escaping () -> Void) { self.label = label; self.isSelected = isSelected; self._theme = SXXWThemeSource(theme); self.onSelect = onSelect }
    public func makeUIView(context: Context) -> SXXWRadio { SXXWRadio(isSelected: isSelected,label: label,theme: theme) }
    public func updateUIView(_ view: SXXWRadio,context: Context) { view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion; view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.isEnabled = enabled; view.label = label; view.isSelectedValue = isSelected; view.onSelect = onSelect }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWRadio,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWRadio,coordinator: ()) { view.onSelect = nil }
}

public struct SXXWRadioGroupView<Value: Hashable>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: Value?
    public var options: [SXXWElementOption<Value>]
    public var axis: NSLayoutConstraint.Axis
    public var onReselect: ((Value) -> Void)?
    public init(options: [SXXWElementOption<Value>],value: Binding<Value?>,axis: NSLayoutConstraint.Axis = .vertical,theme: SXXWUIKitTheme? = nil,onReselect: ((Value) -> Void)? = nil) {
        precondition(Set(options.map(\.value)).count == options.count); self.options = options; _value = value; self.axis = axis; self._theme = SXXWThemeSource(theme); self.onReselect = onReselect
    }
    public final class Coordinator { var parent: SXXWRadioGroupView; init(_ parent: SXXWRadioGroupView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWRadioGroup<Value> { try! SXXWRadioGroup(options: options,value: value,theme: theme) }
    public func updateUIView(_ view: SXXWRadioGroup<Value>,context: Context) {
        context.coordinator.parent = self; view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion; view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.isEnabled = enabled; view.axis = axis; try? view.setOptions(options); view.value = value
        let c = context.coordinator; view.onValueChanged = { [weak c] in c?.parent.value = $0 }; view.onReselect = { [weak c] in c?.parent.onReselect?($0) }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWRadioGroup<Value>,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWRadioGroup<Value>,coordinator: Coordinator) { view.onValueChanged = nil; view.onReselect = nil }
}

public struct SXXWSliderView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var value: Double
    public var configuration: SXXWSliderConfiguration
    public var accessibleName: String,labels: [String],showsStops: Bool,isActive: Bool
    public var onStart: ((Double) -> Void)?,onEnd: ((Double) -> Void)?,onCancel: ((Double) -> Void)?
    public init(value: Binding<Double>,configuration: SXXWSliderConfiguration = try! .init(),accessibleName: String,labels: [String] = [],showsStops: Bool = true,isActive: Bool = true,theme: SXXWUIKitTheme? = nil,onStart: ((Double) -> Void)? = nil,onEnd: ((Double) -> Void)? = nil,onCancel: ((Double) -> Void)? = nil) {
        precondition(value.wrappedValue.isFinite); _value = value; self.configuration = configuration; self.accessibleName = accessibleName; self.labels = labels; self.showsStops = showsStops; self.isActive = isActive; self._theme = SXXWThemeSource(theme); self.onStart = onStart; self.onEnd = onEnd; self.onCancel = onCancel
    }
    public final class Coordinator { var parent: SXXWSliderView; init(_ parent: SXXWSliderView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWSlider { try! SXXWSlider(value: value,configuration: configuration,accessibleName: accessibleName,theme: theme) }
    public func updateUIView(_ view: SXXWSlider,context: Context) {
        context.coordinator.parent = self; view.prefersReducedMotion = systemMotion || hostMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.setConfiguration(configuration); try? view.setValue(value); view.isEnabled = enabled; view.isActive = isActive; if view.labels != labels { view.labels = labels }; view.showsStops = showsStops; view.accessibilityLabel = accessibleName
        let c = context.coordinator
        view.onValueChanged = { [weak c,weak view] next in guard let c else { return }; c.parent.value = next; try? view?.setValue(c.parent.value) }
        view.onStart = { [weak c] in c?.parent.onStart?($0) }; view.onEnd = { [weak c] in c?.parent.onEnd?($0) }; view.onCancel = { [weak c] in c?.parent.onCancel?($0) }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWSlider,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWSlider,coordinator: Coordinator) { view.onStart = nil; view.onValueChanged = nil; view.onEnd = nil; view.onCancel = nil; view.isActive = false }
}

public struct SXXWValueProgressView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    public var value: Double?,shape: SXXWProgressShape,accessibleName: String,isActive: Bool
    public init(value: Double? = nil,shape: SXXWProgressShape = .linear,accessibleName: String,isActive: Bool = true,theme: SXXWUIKitTheme? = nil) { precondition(value?.isFinite ?? true); self.value = value; self.shape = shape; self.accessibleName = accessibleName; self.isActive = isActive; self._theme = SXXWThemeSource(theme) }
    public func makeUIView(context: Context) -> SXXWValueProgress { try! SXXWValueProgress(value: value,shape: shape,accessibleName: accessibleName,theme: theme) }
    public func updateUIView(_ view: SXXWValueProgress,context: Context) { view.prefersReducedMotion = systemMotion || hostMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.shape = shape; try? view.setValue(value); view.isActive = isActive; view.accessibilityLabel = accessibleName }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWValueProgress,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWValueProgress,coordinator: ()) { view.isActive = false }
}

public struct SXXWCountBadgeView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    public var count: Int,cap: Int,showsZero: Bool,mode: SXXWNotificationBadgeMode,accessibleName: String
    public init(count: Int = 0,cap: Int = 99,showsZero: Bool = false,mode: SXXWNotificationBadgeMode = .count,accessibleName: String,theme: SXXWUIKitTheme? = nil) { precondition(count >= 0 && cap > 0 && !accessibleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty); self.count = count; self.cap = cap; self.showsZero = showsZero; self.mode = mode; self.accessibleName = accessibleName; self._theme = SXXWThemeSource(theme) }
    public func makeUIView(context: Context) -> SXXWCountBadge { SXXWCountBadge(count: count,cap: cap,mode: mode,accessibleName: accessibleName,theme: theme) }
    public func updateUIView(_ view: SXXWCountBadge,context: Context) { view.setTheme(theme); view.count = count; view.cap = cap; view.mode = mode; view.showsZero = showsZero; view.accessibleName = accessibleName }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWCountBadge,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
}

public struct SXXWNumberInputView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var text: String
    public var label: String?,placeholder: String?,hint: String?,error: String?,actionTitle: String?
    public var actionImage: UIImage?
    public var numberFormat: SXXWInputNumberFormat,isReadOnly: Bool
    public var onAction: (() -> Void)?,onSubmit: ((String) -> Void)?
    public init(text: Binding<String>,label: String? = nil,placeholder: String? = nil,hint: String? = nil,error: String? = nil,numberFormat: SXXWInputNumberFormat = .init(),isReadOnly: Bool = false,actionTitle: String? = nil,actionImage: UIImage? = nil,theme: SXXWUIKitTheme? = nil,onAction: (() -> Void)? = nil,onSubmit: ((String) -> Void)? = nil) {
        precondition(SXXWInputNumberFormat.isCanonical(text.wrappedValue)); _text = text; self.label = label; self.placeholder = placeholder; self.hint = hint; self.error = error; self.numberFormat = numberFormat; self.isReadOnly = isReadOnly; self.actionTitle = actionTitle; self.actionImage = actionImage; self._theme = SXXWThemeSource(theme); self.onAction = onAction; self.onSubmit = onSubmit
    }
    public final class Coordinator { var parent: SXXWNumberInputView; init(_ parent: SXXWNumberInputView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWNumberInput { SXXWNumberInput(text: text,label: label,placeholder: placeholder,numberFormat: numberFormat,theme: theme) }
    public func updateUIView(_ view: SXXWNumberInput,context: Context) {
        context.coordinator.parent = self; view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion; view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.input.label = label; view.input.placeholder = placeholder; view.input.hint = hint; view.input.error = error; view.numberFormat = numberFormat; view.isEnabled = enabled; view.isReadOnly = isReadOnly; view.actionTitle = actionTitle; view.actionImage = actionImage; _ = view.setText(text)
        let c = context.coordinator; view.onTextChanged = { [weak c,weak view] next in guard let c else { return }; c.parent.text = next; _ = view?.setText(c.parent.text) }; view.onAction = { [weak c] in c?.parent.onAction?() }; view.onSubmit = { [weak c] in c?.parent.onSubmit?($0) }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWNumberInput,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWNumberInput,coordinator: Coordinator) { view.onTextChanged = nil; view.onAction = nil; view.onSubmit = nil }
}

public struct SXXWInputPairView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    @Binding public var first: String
    @Binding public var second: String
    public var firstLabel: String?,secondLabel: String?,isReadOnly: Bool
    public init(first: Binding<String>,second: Binding<String>,firstLabel: String? = nil,secondLabel: String? = nil,isReadOnly: Bool = false,theme: SXXWUIKitTheme? = nil) { _first = first; _second = second; self.firstLabel = firstLabel; self.secondLabel = secondLabel; self.isReadOnly = isReadOnly; self._theme = SXXWThemeSource(theme) }
    public final class Coordinator { var parent: SXXWInputPairView; init(_ parent: SXXWInputPairView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWInputPair { SXXWInputPair(first: first,second: second,firstLabel: firstLabel,secondLabel: secondLabel,theme: theme) }
    public func updateUIView(_ view: SXXWInputPair,context: Context) {
        context.coordinator.parent = self; view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion; view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.isEnabled = enabled; view.isReadOnly = isReadOnly; view.firstInput.label = firstLabel; view.secondInput.label = secondLabel; _ = view.firstInput.setText(first); _ = view.secondInput.setText(second)
        let c = context.coordinator
        view.onFirstChanged = { [weak c, weak view] next in
            guard let c else { return }
            c.parent.first = next
            _ = view?.firstInput.setText(c.parent.first)
        }
        view.onSecondChanged = { [weak c, weak view] next in
            guard let c else { return }
            c.parent.second = next
            _ = view?.secondInput.setText(c.parent.second)
        }
    }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWInputPair,context: Context) -> CGSize? { uiView.sizeThatFits(CGSize(width: proposal.width ?? 344,height: 0)) }
    public static func dismantleUIView(_ view: SXXWInputPair,coordinator: Coordinator) { view.onFirstChanged = nil; view.onSecondChanged = nil }
}

public struct SXXWPopupButtonView<Value,Content: UIView>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.isEnabled) private var enabled
    public var title: String,placement: SXXWPopupPlacement
    private let makeContent: () -> Content
    private let updateContent: (Content,SXXWPopupButton<Value>) -> Void
    public var onResult: (SXXWPresentationResult<Value>) -> Void
    public init(_ title: String,placement: SXXWPopupPlacement = .above,theme: SXXWUIKitTheme? = nil,makeContent: @escaping () -> Content,updateContent: @escaping (Content,SXXWPopupButton<Value>) -> Void = { _,_ in },onResult: @escaping (SXXWPresentationResult<Value>) -> Void) { self.title = title; self.placement = placement; self._theme = SXXWThemeSource(theme); self.makeContent = makeContent; self.updateContent = updateContent; self.onResult = onResult }
    public func makeUIView(context: Context) -> SXXWPopupButton<Value> { SXXWPopupButton(title: title,content: makeContent(),theme: theme) }
    public func updateUIView(_ view: SXXWPopupButton<Value>,context: Context) { view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion; view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.button.title = title; view.placement = placement; view.isEnabled = enabled; view.onResult = onResult; if let content = view.content as? Content { updateContent(content,view) } }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWPopupButton<Value>,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWPopupButton<Value>,coordinator: ()) { view.close(.hostRemoved) }
}

public struct SXXWTooltipView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.isEnabled) private var enabled
    public var title: String,text: String,accessibleName: String
    public init(_ title: String,text: String,accessibleName: String,theme: SXXWUIKitTheme? = nil) { self.title = title; self.text = text; self.accessibleName = accessibleName; self._theme = SXXWThemeSource(theme) }
    public func makeUIView(context: Context) -> SXXWTooltip { SXXWTooltip(title: title,text: text,accessibleName: accessibleName,theme: theme) }
    public func updateUIView(_ view: SXXWTooltip,context: Context) { view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.button.title = title; view.button.accessibilityLabel = accessibleName; view.text = text; view.isEnabled = enabled }
    @available(iOS 16.0, *) public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWTooltip,context: Context) -> CGSize? { sxxwElementFittingSize(uiView,proposal: proposal) }
    public static func dismantleUIView(_ view: SXXWTooltip,coordinator: ()) { view.activePopup?.cancel(.hostRemoved,animated: false) }
}
#endif
