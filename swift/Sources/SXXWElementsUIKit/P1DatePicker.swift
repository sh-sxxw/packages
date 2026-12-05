#if canImport(UIKit)
import UIKit

@MainActor private func sxxwDateTrigger(_ placeholder: String,theme: SXXWUIKitTheme) -> SXXWButton {
    let button = SXXWButton(placeholder,variant: .outlined,size: .large,theme: theme)
    button.trailingImage = UIImage(systemName: "calendar")?.withAlignmentRectInsets(.zero)
    button.visualHeightOverride = 32; button.horizontalPaddingOverride = 10; button.styleTransitionDuration = 0.12; button.styleTransitionCurve = .standard
    button.recipe = { t,b in
        b.visualBackgroundColor = t.componentColor(.datePickerControl); b.setContentForeground(t.componentColor(.datePickerValue)); b.titleLabel.font = sxxwP1Font(t,.bodySmall,size: 13)
        b.setIconGeometry(size: 14,spacing: 6); b.setTrailingIconColor(t.componentColor(.datePickerFaint))
        b.visualBorderWidth = b.isFocused && t.appearance == .light ? 2 : 1; b.visualBorderColor = t.componentColor(b.isEnabled && (b.isFocused || (t.appearance == .dark && b.isSelected)) ? .datePickerFocus : b.isEnabled && b.isHovered ? .datePickerHoverBorder : .datePickerBorder); b.visualCornerRadius = t.appearance == .dark ? 8 : 4
        b.alpha = b.isEnabled ? 1 : 0.5
        b.layer.borderWidth = 0
    }; return button
}
@MainActor private func sxxwDateTriggerValue(_ button: SXXWButton,value: @escaping () -> String?) {
    let recipe = button.recipe
    button.recipe = { t,b in
        recipe?(t,b)
        let current = value(); b.accessibilityValue = current
        b.setContentForeground(t.componentColor(current == nil ? .datePickerFaint : .datePickerValue)); b.setTrailingIconColor(t.componentColor(.datePickerFaint))
    }
}
@MainActor private func sxxwLocalPresenter(_ view: UIView) -> UIViewController? {
    var node: UIResponder? = view
    while let current = node { if let controller = current as? UIViewController { return controller }; node = current.next }; return nil
}

@MainActor
public final class SXXWDatePicker: SXXWElementView {
    public let button: SXXWButton
    public var value: SXXWCivilDate? { didSet { if oldValue != value { activeController?.calendar.setDate(value) }; updateTitle() } }
    public var dateConstraints: SXXWDateConstraints { didSet { if oldValue != dateConstraints { activeController?.calendar.setConstraints(dateConstraints) } } }
    public var initialMonth: SXXWCivilDate { didSet { if oldValue != initialMonth { activeController?.calendar.setDisplayedMonth(initialMonth) } } }
    public var placeholder: String { didSet { updateTitle() } }
    public var confirmTitle: String { didSet { activeController?.calendar.confirmButton.title = confirmTitle } }
    public var cancelTitle: String { didSet { activeController?.calendar.cancelButton.title = cancelTitle } }
    public var isEnabled = true { didSet { button.isEnabled = isEnabled; if !isEnabled { activeController?.cancel(.programmatic,animated: false) } } }
    public var onValueChanged: ((SXXWCivilDate) -> Void)? { didSet { resultRelay.onValue = onValueChanged } }
    public var onResult: ((SXXWPresentationResult<SXXWCivilDate>) -> Void)? { didSet { resultRelay.onResult = onResult } }
    private let resultRelay = SXXWP1ResultRelay<SXXWCivilDate>()
    public private(set) var activeController: SXXWDatePickerController?
    public var weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"] { didSet { precondition(weekdayLabels.count == 7); activeController?.calendar.weekdayLabels = weekdayLabels } }
    public init(value: SXXWCivilDate?,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),placeholder: String,confirmTitle: String,cancelTitle: String,theme: SXXWUIKitTheme) {
        self.value = value; self.initialMonth = initialMonth; self.dateConstraints = constraints; self.placeholder = placeholder; self.confirmTitle = confirmTitle; self.cancelTitle = cancelTitle
        button = sxxwDateTrigger(placeholder,theme: theme); super.init(theme: theme); pin(button,in: self); button.onPress = { [weak self] in _ = self?.show() }; sxxwDateTriggerValue(button) { [weak self] in self?.value?.key }; updateTitle()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateTitle() { button.title = value?.key ?? placeholder; button.accessibilityValue = value?.key; button.refreshTheme(); invalidateIntrinsicContentSize() }
    @discardableResult public func show() -> Bool {
        guard isEnabled,activeController == nil,let presenter = sxxwLocalPresenter(self) else { return false }
        let relay = resultRelay
        let popup = SXXWDatePickerController(date: value,initialMonth: value?.firstOfMonth ?? initialMonth,constraints: dateConstraints,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme) { [weak self,relay] result in
            self?.activeController = nil; self?.button.isSelected = false; self?.button.refreshTheme(); relay.deliver(result); self?.updateTitle()
        }
        popup.prefersReducedMotion = sxxwIsMotionReduced(for: self); popup.calendar.weekdayLabels = weekdayLabels
        guard popup.present(from: presenter,anchor: button) else { return false }; activeController = popup; button.isSelected = true; button.refreshTheme(); return true
    }
    public func close(_ reason: SXXWDismissReason = .programmatic) { activeController?.cancel(reason) }
    public override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { activeController?.cancel(.hostRemoved,animated: false) } }
    internal override func motionPreferenceDidChange() { activeController?.prefersReducedMotion = sxxwIsMotionReduced(for: self) }
    public override var intrinsicContentSize: CGSize { button.intrinsicContentSize }
    public override func applyTheme(_ t: SXXWResolvedTheme) { button.setTheme(theme); activeController?.setTheme(theme) }
}

@MainActor
public final class SXXWDateRangePicker: SXXWElementView {
    public let button: SXXWButton
    public var value: SXXWDateRange? { didSet { if oldValue != value { activeController?.calendar.setRange(value) }; updateTitle() } }
    public var dateConstraints: SXXWDateConstraints { didSet { if oldValue != dateConstraints { activeController?.calendar.setConstraints(dateConstraints) } } }
    public var initialMonth: SXXWCivilDate { didSet { if oldValue != initialMonth { activeController?.calendar.setDisplayedMonth(initialMonth) } } }
    public var placeholder: String { didSet { updateTitle() } }
    public var confirmTitle: String { didSet { activeController?.calendar.confirmButton.title = confirmTitle } }
    public var cancelTitle: String { didSet { activeController?.calendar.cancelButton.title = cancelTitle } }
    public var isEnabled = true { didSet { button.isEnabled = isEnabled; if !isEnabled { activeController?.cancel(.programmatic,animated: false) } } }
    public var onValueChanged: ((SXXWDateRange) -> Void)? { didSet { resultRelay.onValue = onValueChanged } }
    public var onResult: ((SXXWPresentationResult<SXXWDateRange>) -> Void)? { didSet { resultRelay.onResult = onResult } }
    private let resultRelay = SXXWP1ResultRelay<SXXWDateRange>()
    public private(set) var activeController: SXXWDateRangePickerController?
    public var weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"] { didSet { precondition(weekdayLabels.count == 7); activeController?.calendar.weekdayLabels = weekdayLabels } }
    public init(value: SXXWDateRange?,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),placeholder: String,confirmTitle: String,cancelTitle: String,theme: SXXWUIKitTheme) {
        self.value = value; self.initialMonth = initialMonth; self.dateConstraints = constraints; self.placeholder = placeholder; self.confirmTitle = confirmTitle; self.cancelTitle = cancelTitle
        button = sxxwDateTrigger(placeholder,theme: theme); super.init(theme: theme); pin(button,in: self); button.onPress = { [weak self] in _ = self?.show() }; sxxwDateTriggerValue(button) { [weak self] in self?.value.map { $0.start.key+" — "+$0.end.key } }; updateTitle()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateTitle() { button.title = value.map { $0.start.key+" → "+$0.end.key } ?? placeholder; button.accessibilityValue = value.map { $0.start.key+" — "+$0.end.key }; button.refreshTheme(); invalidateIntrinsicContentSize() }
    @discardableResult public func show() -> Bool {
        guard isEnabled,activeController == nil,let presenter = sxxwLocalPresenter(self) else { return false }
        let relay = resultRelay
        let popup = SXXWDateRangePickerController(range: value,initialMonth: value?.start.firstOfMonth ?? initialMonth,constraints: dateConstraints,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme) { [weak self,relay] result in
            self?.activeController = nil; self?.button.isSelected = false; self?.button.refreshTheme(); relay.deliver(result); self?.updateTitle()
        }
        popup.prefersReducedMotion = sxxwIsMotionReduced(for: self); popup.calendar.weekdayLabels = weekdayLabels
        guard popup.present(from: presenter,anchor: button) else { return false }; activeController = popup; button.isSelected = true; button.refreshTheme(); return true
    }
    public func close(_ reason: SXXWDismissReason = .programmatic) { activeController?.cancel(reason) }
    public override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { activeController?.cancel(.hostRemoved,animated: false) } }
    internal override func motionPreferenceDidChange() { activeController?.prefersReducedMotion = sxxwIsMotionReduced(for: self) }
    public override var intrinsicContentSize: CGSize { button.intrinsicContentSize }
    public override func applyTheme(_ t: SXXWResolvedTheme) { button.setTheme(theme); activeController?.setTheme(theme) }
}
#endif
