#if canImport(UIKit)
import UIKit

@MainActor internal func sxxwP1Font(_ t: SXXWResolvedTheme,_ role: SXXWTextRole,size: CGFloat) -> UIFont {
    let font = t.font(role),base = t.fontSize(role)
    return font.withSize(size*(base > 0 ? font.pointSize/base : 1))
}

@MainActor
public final class SXXWDateCalendar: SXXWElementView {
    public private(set) var draft: SXXWDateSelectionDraft
    public private(set) var displayedMonth: SXXWCivilDate
    public var isEnabled = true { didSet { render() } }
    public var onDateConfirmed: ((SXXWCivilDate) -> Void)?
    public var onRangeConfirmed: ((SXXWDateRange) -> Void)?
    public var onCancelled: (() -> Void)?
    public var onDraftChanged: (() -> Void)?
    public var monthTitle: ((SXXWCivilDate) -> String)? { didSet { render() } }
    public var weekdayLabels: [String] = ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"] { didSet { precondition(weekdayLabels.count == 7); render() } }
    public let confirmButton: SXXWButton
    public let cancelButton: SXXWButton
    public let previousButton: SXXWButton
    public let nextButton: SXXWButton
    private let titleLabel = UILabel()
    private var weekdays: [UILabel] = [],days: [SXXWCalendarDay] = []
    private var hoveredDate: SXXWCivilDate?,focusedDate: SXXWCivilDate?
    internal var resetsDraftAfterConfirmation = true
    public init(date: SXXWCivilDate?,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),confirmTitle: String,cancelTitle: String,theme: SXXWUIKitTheme) {
        draft = .init(date: date,constraints: constraints); displayedMonth = initialMonth.firstOfMonth
        confirmButton = SXXWButton(confirmTitle,theme: theme); cancelButton = SXXWButton(cancelTitle,variant: .text,theme: theme)
        previousButton = SXXWButton("‹",variant: .text,theme: theme); nextButton = SXXWButton("›",variant: .text,theme: theme)
        super.init(theme: theme); configure()
    }
    public init(range: SXXWDateRange?,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),confirmTitle: String,cancelTitle: String,theme: SXXWUIKitTheme) {
        draft = .init(range: range,constraints: constraints); displayedMonth = initialMonth.firstOfMonth
        confirmButton = SXXWButton(confirmTitle,theme: theme); cancelButton = SXXWButton(cancelTitle,variant: .text,theme: theme)
        previousButton = SXXWButton("‹",variant: .text,theme: theme); nextButton = SXXWButton("›",variant: .text,theme: theme)
        super.init(theme: theme); configure()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func configure() {
        isOpaque = false; titleLabel.textAlignment = .center; titleLabel.adjustsFontForContentSizeCategory = true; titleLabel.accessibilityTraits = .header
        addSubview(titleLabel)
        for button in [previousButton,nextButton] { addSubview(button); button.visualHeightOverride = 22; button.visualWidthOverride = 22; button.horizontalPaddingOverride = 0; button.styleTransitionDuration = 0.12; button.recipe = { t,b in b.setContentForeground(t.color(.contentSecondary)); b.titleLabel.font = sxxwP1Font(t,.bodySmall,size: 16); b.visualBackgroundColor = b.isHovered ? t.componentColor(.datePickerHover) : .clear; b.visualCornerRadius = 4; b.layer.borderWidth = 0; b.visualBorderWidth = b.isEnabled && b.isFocused ? 2 : 0; b.visualBorderColor = t.componentColor(.datePickerFocus) } }
        previousButton.accessibilityLabel = "Previous month"; nextButton.accessibilityLabel = "Next month"
        previousButton.onPress = { [weak self] in self?.moveMonth(-1) }; nextButton.onPress = { [weak self] in self?.moveMonth(1) }
        for _ in 0..<7 { let l = UILabel(); l.textAlignment = .center; l.isAccessibilityElement = false; l.adjustsFontForContentSizeCategory = true; weekdays.append(l); addSubview(l) }
        for _ in 0..<42 { let day = SXXWCalendarDay(theme: theme); days.append(day); addSubview(day)
            day.onPress = { [weak self,weak day] in if let date = day?.date { self?.select(date) } }
            day.onHover = { [weak self,weak day] hover in self?.hoveredDate = hover ? day?.date : nil; self?.render() }
            day.recipe = { [weak self] day,t in self?.style(day,t) }
        }
        addSubview(cancelButton); addSubview(confirmButton)
        for button in [cancelButton,confirmButton] {
            button.visualHeightOverride = 32; button.horizontalPaddingOverride = 10; button.styleTransitionDuration = 0.12; button.styleTransitionCurve = .standard
            button.recipe = { [weak self] t,b in
                let confirming = b === self?.confirmButton
                b.visualBackgroundColor = t.componentColor(confirming ? .datePickerEndpoint : .datePickerControl)
                b.setContentForeground(t.componentColor(confirming ? .datePickerEndpointForeground : .datePickerValue))
                b.titleLabel.font = sxxwP1Font(t,.bodySmall,size: 13); b.visualCornerRadius = 4; b.layer.borderWidth = 0; b.visualBorderWidth = b.isEnabled && b.isFocused ? 2 : 0; b.visualBorderColor = t.componentColor(.datePickerFocus); b.alpha = b.isEnabled ? 1 : 0.3
            }
        }
        cancelButton.onPress = { [weak self] in self?.cancelSelection() }; confirmButton.onPress = { [weak self] in self?.confirmSelection() }
        refreshTheme(); render()
    }
    public func setDate(_ date: SXXWCivilDate?) { if date != draft.committedDate,let date { displayedMonth = date.firstOfMonth }; draft.synchronize(date: date); render() }
    public func setRange(_ range: SXXWDateRange?) { if range != draft.committedRange,let range { displayedMonth = range.start.firstOfMonth }; draft.synchronize(range: range); render() }
    public func setConstraints(_ constraints: SXXWDateConstraints) { guard constraints != draft.constraints else { return }; draft.constraints = constraints; render() }
    public func moveMonth(_ delta: Int) { guard isEnabled,let next = displayedMonth.addingMonths(delta) else { return }; displayedMonth = next.firstOfMonth; render() }
    public func setDisplayedMonth(_ month: SXXWCivilDate) { guard month.firstOfMonth != displayedMonth else { return }; displayedMonth = month.firstOfMonth; render() }
    public func select(_ date: SXXWCivilDate) {
        guard isEnabled else { return }
        let previousStart = draft.start, previousEnd = draft.end
        guard draft.select(date) else { return }
        focusedDate = date
        if date.month != displayedMonth.month || date.year != displayedMonth.year { displayedMonth = date.firstOfMonth }
        hoveredDate = nil; render()
        if draft.start != previousStart || draft.end != previousEnd { onDraftChanged?() }
    }
    public func confirmSelection() {
        guard isEnabled,draft.canConfirm else { return }
        if draft.mode == .single,let date = draft.start { onDateConfirmed?(date) }
        else if let range = draft.range { onRangeConfirmed?(range) }
        if resetsDraftAfterConfirmation { draft.cancel(); render() }
    }
    public func cancelSelection() { draft.cancel(); hoveredDate = nil; render(); onCancelled?() }
    public func moveFocus(days delta: Int) {
        guard isEnabled else { return }
        var candidate = (focusedDate ?? draft.start ?? displayedMonth).addingDays(delta)
        for _ in 0...draft.constraints.disabledDates.count {
            guard var date = candidate else { return }
            if let minimum = draft.constraints.minimum,date < minimum { date = minimum }
            if let maximum = draft.constraints.maximum,date > maximum { date = maximum }
            if draft.constraints.allows(date) { focusedDate = date; displayedMonth = date.firstOfMonth; render(); if let button = days.first(where: { $0.date == date }) { if #available(iOS 15.0, *) { UIFocusSystem.focusSystem(for: button)?.requestFocusUpdate(to: button) }; setNeedsFocusUpdate(); updateFocusIfNeeded() }; return }
            candidate = date.addingDays(delta < 0 ? -1 : 1)
        }
    }
    public override func pressesEnded(_ presses: Set<UIPress>,with event: UIPressesEvent?) {
        if #available(iOS 13.4, *),let key = presses.first?.key?.keyCode {
            let rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
            if key == .keyboardLeftArrow || key == .keyboardRightArrow { moveFocus(days: (key == .keyboardLeftArrow ? -1 : 1)*(rtl ? -1 : 1)); return }
            if key == .keyboardUpArrow || key == .keyboardDownArrow { moveFocus(days: key == .keyboardUpArrow ? -7 : 7); return }
        }
        super.pressesEnded(presses,with: event)
    }
    private func render() {
        let month = displayedMonth
        titleLabel.text = monthTitle?(month) ?? String(format: "%04d-%02d",month.year,month.month)
        let first = month.ordinal-month.weekday
        for (index,button) in days.enumerated() {
            button.date = SXXWCivilDate.fromOrdinal(first+index); button.label.text = button.date.map { String($0.day) }
            button.accessibilityLabel = button.date?.key; button.isEnabled = isEnabled && (button.date.map(draft.constraints.allows) ?? false); button.isHidden = button.date == nil; button.refreshTheme()
        }
        for (index,label) in weekdays.enumerated() { label.text = weekdayLabels[index] }
        previousButton.isEnabled = isEnabled && month.addingMonths(-1) != nil; nextButton.isEnabled = isEnabled && month.addingMonths(1) != nil
        confirmButton.isEnabled = isEnabled && draft.canConfirm; cancelButton.isEnabled = isEnabled
        setNeedsLayout(); invalidateIntrinsicContentSize()
    }
    private func style(_ button: SXXWCalendarDay,_ t: SXXWResolvedTheme) {
        guard let date = button.date else { return }
        var range = draft.range
        if draft.mode == .range,range == nil,let start = draft.start,let hover = hoveredDate,let candidate = try? SXXWDateRange(start: min(start,hover),end: max(start,hover)),draft.constraints.allows(candidate) { range = candidate }
        let begin = range?.start ?? draft.start,finish = range?.end
        let endpoint = date == begin || date == finish,inside = range.map { date >= $0.start && date <= $0.end } ?? false
        let outside = date.month != displayedMonth.month || date.year != displayedMonth.year
        button.label.font = sxxwP1Font(t,.bodySmall,size: 12)
        let foreground = t.componentColor(!button.isEnabled ? .datePickerMuted : endpoint ? .datePickerEndpointForeground : outside ? .datePickerMuted : .datePickerValue)
        let fill = t.componentColor(endpoint ? (button.isHovered ? .datePickerEndpointHover : .datePickerEndpoint) : inside ? .datePickerRange : .datePickerHover)
        let background = endpoint || inside || button.isHovered ? fill : UIColor.clear
        var corners: UIRectCorner = []
        let rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if date == begin { corners.formUnion(rtl ? [.topRight,.bottomRight] : [.topLeft,.bottomLeft]) }
        if date == finish || draft.mode == .single || draft.end == nil { corners.formUnion(rtl ? [.topLeft,.bottomLeft] : [.topRight,.bottomRight]) }
        if !endpoint && !inside { corners = .allCorners }
        button.corners = corners; button.setColors(background: background,foreground: foreground,outline: t.componentColor(.datePickerFocus))
        button.alpha = !button.isEnabled ? 0.3 : outside ? 0.5 : 1
        button.accessibilityTraits = endpoint || inside ? [.button,.selected] : .button
        if !button.isEnabled { button.accessibilityTraits.insert(.notEnabled) }
    }
    private var metrics: (header: CGFloat,week: CGFloat,cell: CGFloat) {
        let t = theme.resolve(for: traitCollection)
        return (max(22,sxxwP1Font(t,.titleSmall,size: 13).lineHeight+4),max(24,sxxwP1Font(t,.bodySmall,size: 11).lineHeight+6),max(30,sxxwP1Font(t,.bodySmall,size: 12).lineHeight+10))
    }
    public override var intrinsicContentSize: CGSize { let m = metrics; return CGSize(width: 268,height: 20+m.header+8+m.week+2+m.cell*6+8+48) }
    public override func layoutSubviews() {
        super.layoutSubviews(); let m = metrics,w = max(0,bounds.width-20),rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
        titleLabel.frame = CGRect(x: 54,y: 10,width: max(0,bounds.width-108),height: m.header)
        previousButton.frame = CGRect(x: -3,y: 10+(m.header-48)/2,width: 48,height: 48); nextButton.frame = CGRect(x: bounds.width-45,y: 10+(m.header-48)/2,width: 48,height: 48)
        for index in 0..<7 { weekdays[index].frame = CGRect(x: 10+w/7*CGFloat(rtl ? 6-index : index),y: 10+m.header+8,width: w/7,height: m.week) }
        let top = 10+m.header+8+m.week+2
        for (index,button) in days.enumerated() { let column = index%7; button.frame = CGRect(x: 10+w/7*CGFloat(rtl ? 6-column : column),y: top+CGFloat(index/7)*m.cell,width: w/7,height: m.cell) }
        let footer = top+m.cell*6+8
        cancelButton.frame = CGRect(x: 10,y: footer,width: (w-8)/2,height: 48); confirmButton.frame = CGRect(x: 18+(w-8)/2,y: footer,width: (w-8)/2,height: 48)
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        backgroundColor = t.componentColor(.datePickerPanel); layer.cornerRadius = t.appearance == .dark ? 8 : 6; layer.borderWidth = 1; layer.borderColor = t.componentColor(.datePickerBorder).cgColor
        titleLabel.font = sxxwP1Font(t,.titleSmall,size: 13); titleLabel.textColor = t.componentColor(.datePickerValue)
        for label in weekdays { label.font = sxxwP1Font(t,.bodySmall,size: 11); label.textColor = t.componentColor(.datePickerFaint) }
        for button in [previousButton,nextButton,cancelButton,confirmButton] { button.setTheme(theme) }; for day in days { day.setTheme(theme) }
        invalidateIntrinsicContentSize(); setNeedsLayout()
    }
}

@MainActor private final class SXXWCalendarDay: SXXWElementControl {
    var date: SXXWCivilDate?
    let label = UILabel()
    var recipe: ((SXXWCalendarDay,SXXWResolvedTheme) -> Void)?
    var corners: UIRectCorner = .allCorners
    var onPress: (() -> Void)?
    var onHover: ((Bool) -> Void)?
    private var colors: [UIColor] = [],targets: [UIColor] = []
    override init(theme: SXXWUIKitTheme) { super.init(theme: theme); isOpaque = false; addSubview(label); label.textAlignment = .center; label.isUserInteractionEnabled = false; label.adjustsFontForContentSizeCategory = true; addGestureRecognizer(UIHoverGestureRecognizer(target: self,action: #selector(hover(_:)))) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    @objc private func hover(_ gesture: UIHoverGestureRecognizer) { onHover?(gesture.state == .began || gesture.state == .changed) }
    override func activate() { guard isEnabled else { return }; onPress?() }
    func setColors(background: UIColor,foreground: UIColor,outline: UIColor) {
        let next = [background,foreground,outline]; guard next != targets else { return }; elementMotion.sampleNow(); let from = colors.isEmpty ? next : colors; targets = next
        elementMotion.animate("dateColors",duration: 0.12) { [weak self] p in guard let self else { return }; self.colors = zip(from,next).map { sxxwMixColor($0.0,$0.1,SXXWMotionCurve.standard.value(p)) }; self.label.textColor = self.colors[1]; self.setNeedsDisplay() }
    }
    override func layoutSubviews() { super.layoutSubviews(); label.frame = bounds }
    override func applyTheme(_ t: SXXWResolvedTheme) { recipe?(self,t) }
    override func draw(_ rect: CGRect) {
        guard colors.count == 3 else { return }; colors[0].setFill(); UIBezierPath(roundedRect: bounds,byRoundingCorners: corners,cornerRadii: CGSize(width: 4,height: 4)).fill()
        if isFocused { colors[2].setStroke(); let path = UIBezierPath(roundedRect: bounds.insetBy(dx: 1,dy: 1),cornerRadius: 4); path.lineWidth = 2; path.stroke() }
    }
}

@MainActor
public final class SXXWDatePickerController: SXXWPopupController<SXXWCivilDate> {
    public let calendar: SXXWDateCalendar
    public init(date: SXXWCivilDate?,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),confirmTitle: String,cancelTitle: String,theme: SXXWUIKitTheme,onResult: @escaping (SXXWPresentationResult<SXXWCivilDate>) -> Void) {
        calendar = SXXWDateCalendar(date: date,initialMonth: initialMonth,constraints: constraints,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme)
        super.init(content: calendar,theme: theme,onResult: onResult); appearance = .datePicker; maximumWidth = 268; contentPadding = 0; gap = 6; showsArrow = false; placement = .below
        anchorRect = { ($0 as? SXXWButton)?.visualFrame ?? $0.bounds }
        calendar.resetsDraftAfterConfirmation = false; calendar.onDateConfirmed = { [weak self] in self?.finish(.value($0)) }; calendar.onCancelled = { [weak self] in self?.cancel(.cancelButton) }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
}

@MainActor
public final class SXXWDateRangePickerController: SXXWPopupController<SXXWDateRange> {
    public let calendar: SXXWDateCalendar
    public init(range: SXXWDateRange?,initialMonth: SXXWCivilDate,constraints: SXXWDateConstraints = try! .init(),confirmTitle: String,cancelTitle: String,theme: SXXWUIKitTheme,onResult: @escaping (SXXWPresentationResult<SXXWDateRange>) -> Void) {
        calendar = SXXWDateCalendar(range: range,initialMonth: initialMonth,constraints: constraints,confirmTitle: confirmTitle,cancelTitle: cancelTitle,theme: theme)
        super.init(content: calendar,theme: theme,onResult: onResult); appearance = .datePicker; maximumWidth = 268; contentPadding = 0; gap = 6; showsArrow = false; placement = .below
        anchorRect = { ($0 as? SXXWButton)?.visualFrame ?? $0.bounds }
        calendar.resetsDraftAfterConfirmation = false; calendar.onRangeConfirmed = { [weak self] in self?.finish(.value($0)) }; calendar.onCancelled = { [weak self] in self?.cancel(.cancelButton) }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
}
#endif
