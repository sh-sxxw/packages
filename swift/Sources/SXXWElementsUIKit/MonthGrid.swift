#if canImport(UIKit)
import CoreText
import UIKit

/// A controlled, six-row Gregorian month. The host supplies all visible and spoken text.
@MainActor
public final class SXXWMonthGrid: SXXWElementView, UIGestureRecognizerDelegate {
    public enum Marker: Equatable, Sendable { case none, dot, ring, ellipsis, hexagon }

    public struct Day: Equatable, Sendable {
        public let title: String
        public let marker: Marker
        public let isEnabled: Bool
        public let accessibilityLabel: String
        public let accessibilityValue: String?
        public let accessibilityIdentifier: String?

        public init(title: String, marker: Marker = .none, isEnabled: Bool = true,
                    accessibilityLabel: String, accessibilityValue: String? = nil,
                    accessibilityIdentifier: String? = nil) {
            self.title = title
            self.marker = marker
            self.isEnabled = isEnabled
            self.accessibilityLabel = accessibilityLabel
            self.accessibilityValue = accessibilityValue
            self.accessibilityIdentifier = accessibilityIdentifier
        }
    }

    public struct Page: Equatable, Sendable {
        public let month: SXXWCivilDate
        public let firstWeekday: Int
        public let weekdayLabels: [String]
        public let days: [Day]
        public var selectedDay: Int?

        /// Sunday is 1, as in Foundation. Labels start with that first weekday.
        /// Supply one day per date in order, and a one-based selection or nil.
        public init(month: SXXWCivilDate, firstWeekday: Int, weekdayLabels: [String],
                    days: [Day], selectedDay: Int?) {
            precondition((1...7).contains(firstWeekday) && weekdayLabels.count == 7)
            precondition(days.count == SXXWCivilDate.days(in: month.month, year: month.year))
            self.month = month.firstOfMonth
            self.firstWeekday = firstWeekday
            self.weekdayLabels = weekdayLabels
            self.days = days
            self.selectedDay = selectedDay
        }
    }

    /// A one-based day requested by the user. Commit with select(day:animated:) or update.
    public var onSelect: ((Int) -> Void)?
    /// Supply a new page in response to -1 (previous month) or +1 (next month).
    public var onPage: ((Int) -> Void)?

    /// An explicit tint overrides the calendar endpoint. Nil restores this grid's theme,
    /// even when its container has a different tint.
    public override var tintColor: UIColor! {
        get { super.tintColor }
        set {
            guard localTint != newValue else { return }
            localTint = newValue
            refreshTheme()
        }
    }
    private var localTint: UIColor?

    /// Foreground on a filled hexagon. Nil follows the theme's date picker endpoint.
    public var selectedTitleColor: UIColor? {
        didSet {
            guard selectedTitleColor != oldValue else { return }
            current.selectedTitleColor = selectedTitleColor
            preview.selectedTitleColor = selectedTitleColor
        }
    }

    public var isEnabled = true {
        didSet {
            guard isEnabled != oldValue else { return }
            if !isEnabled { resetPaging() }
            pan.isEnabled = isEnabled
            current.setEnabled(isEnabled)
            preview.setEnabled(isEnabled)
        }
    }

    private var previous: Page?
    private var nextPage: Page?
    private var current = Panel()
    private var preview = Panel()
    private lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(drag(_:)))
    private var dragging = false
    private var requested: Int?
    private var lastDirection: UIUserInterfaceLayoutDirection?
    private var axis: CGFloat { effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1 }
    private var paging: Bool { dragging || requested != nil || elementMotion.contains("page") }
    internal var indicatorFrame: CGRect? { current.indicator.isHidden ? nil : current.indicator.frame }

    public override init(theme: SXXWUIKitTheme? = nil) {
        super.init(theme: theme)
        clipsToBounds = true
        for panel in [current, preview] {
            addSubview(panel)
            panel.onSelect = { [weak self, weak panel] day in
                guard let self, panel === self.current, self.isEnabled, !self.paging,
                      day != self.current.page?.selectedDay else { return }
                self.onSelect?(day)
            }
        }
        preview.hidePreview()
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        addGestureRecognizer(pan)
        refreshTheme()
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init(theme:)") }

    public override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: 28 + 6 * 44) }
    public override func sizeThatFits(_ size: CGSize) -> CGSize {
        CGSize(width: size.width > 0 ? size.width : 7 * 44, height: intrinsicContentSize.height)
    }

    public override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.tintColor = localTint ?? resolved.componentColor(.datePickerEndpoint)
        let style = MonthStyle(resolved, tint: localTint)
        current.applyTheme(style)
        preview.applyTheme(style)
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        let direction = effectiveUserInterfaceLayoutDirection
        guard current.bounds.width != bounds.width || direction != lastDirection else { return }
        lastDirection = direction
        resetPaging()
        elementMotion.cancel("selection")
        for panel in [current, preview] {
            panel.frame = CGRect(x: 0, y: 0, width: bounds.width, height: intrinsicContentSize.height)
            panel.arrange(rtl: direction == .rightToLeft)
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { resetPaging() }
    }

    /// Updates are silent. Adjacent pages are optional, and set the ends of the swipe range.
    public func update(_ page: Page, previous: Page? = nil, next: Page? = nil, animated: Bool = false) {
        self.previous = previous
        nextPage = next
        guard let old = current.page, old.month != page.month else {
            current.show(page, motion: elementMotion, animated: animated)
            if dragging { move(by: pan.translation(in: self).x) }
            return
        }

        let delta = page.month > old.month ? 1 : -1
        let offset = current.frame.minX
        let shouldSlide = requested == delta || (animated && old.month.addingMonths(delta) == page.month)
        let shift = axis * CGFloat(delta) * bounds.width
        if shouldSlide && elementMotion.contains("page") && shift * offset > 0 {
            // Repeated arrows in the same direction replace the incoming content in place.
            // Starting a second slide from offset + shift would leave the viewport uncovered.
            current.show(page, motion: elementMotion)
            return
        }
        resetPaging()
        elementMotion.cancel("selection", finish: true)
        if shouldSlide && elementMotion.canAnimate && bounds.width > 0 {
            // Promote the page already under the finger. Its old neighbour slides offscreen.
            swap(&current, &preview)
            preview.accessibilityElementsHidden = true
            preview.isUserInteractionEnabled = false
            preview.isHidden = false
            current.isHidden = false
            current.accessibilityElementsHidden = false
            current.isUserInteractionEnabled = true
            current.show(page)
            current.frame.origin.x = shift * offset <= 0 ? offset + shift : shift
            settle(neighbour: -shift)
        } else {
            current.show(page)
        }
    }

    /// Changes only the old and new selected cells, without sending onSelect.
    public func select(day: Int?, animated: Bool) {
        guard var page = current.page, page.selectedDay != day else { return }
        page.selectedDay = day
        current.show(page, motion: elementMotion, animated: animated)
    }

    public override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === pan else { return super.gestureRecognizerShouldBegin(gestureRecognizer) }
        let velocity = pan.velocity(in: self)
        return isEnabled && !paging && bounds.width > 0 && onPage != nil
            && (previous != nil || nextPage != nil) && abs(velocity.x) > 1.5 * abs(velocity.y)
    }

    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                                  shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === pan, let scroll = other.view as? UIScrollView,
              scroll.panGestureRecognizer === other, isDescendant(of: scroll) else { return false }
        let velocity = pan.velocity(in: self)
        return abs(velocity.y) >= abs(velocity.x)
    }

    @objc func drag(_ gesture: UIPanGestureRecognizer) {
        let distance = gesture.translation(in: self).x
        if gesture.state == .began { dragging = true }
        guard dragging else { return }
        switch gesture.state {
        case .began, .changed:
            move(by: distance)
        case .ended:
            move(by: distance)
            let projected = distance + gesture.velocity(in: self).x * 0.2
            let flick = abs(distance) >= 24 && abs(projected) >= bounds.width * 0.55 && distance * projected > 0
            let commit = abs(distance) >= max(60, bounds.width * 0.22) || flick
            dragging = false
            if commit && requestPage(distance * axis < 0 ? 1 : -1) { return }
            settle(neighbour: preview.frame.minX - current.frame.minX)
        default:
            dragging = false
            settle(neighbour: preview.frame.minX - current.frame.minX)
        }
    }

    private func move(by distance: CGFloat) {
        let direction: CGFloat = distance < 0 ? 1 : -1
        let page = direction * axis > 0 ? nextPage : previous
        preview.isHidden = page == nil
        if let page { preview.show(page) }
        let offset = min(abs(distance), bounds.width) * (page == nil ? 0.14 : 1)
        current.frame.origin.x = -direction * offset
        preview.frame.origin.x = direction * (bounds.width - offset)
    }

    private func requestPage(_ delta: Int) -> Bool {
        guard isEnabled, !paging, let onPage, (delta == 1 ? nextPage : previous) != nil else { return false }
        requested = delta
        onPage(delta)
        // A synchronous update has already promoted the preview. A deferred response
        // can still pick up the current offset while an unaccepted drag springs back.
        if requested != nil { settle(neighbour: preview.frame.minX - current.frame.minX) }
        return true
    }

    public override func accessibilityScroll(_ direction: UIAccessibilityScrollDirection) -> Bool {
        let delta: Int
        switch direction {
        case .next: delta = 1
        case .previous: delta = -1
        case .left: delta = Int(axis)
        case .right: delta = -Int(axis)
        default: return false
        }
        return requestPage(delta)
    }

    private func settle(neighbour: CGFloat) {
        let start = current.frame.minX
        current.isUserInteractionEnabled = false
        elementMotion.animate("page", duration: start == 0 ? 0 : 0.28) { [weak self] progress in
            guard let self else { return }
            let offset = start * (1 - SXXWMotionCurve.out.value(progress))
            self.current.frame.origin.x = offset
            self.preview.frame.origin.x = offset + neighbour
        } completion: { [weak self] in
            self?.resetPaging()
        }
    }

    private func resetPaging() {
        dragging = false
        requested = nil
        elementMotion.cancel("page")
        current.frame.origin.x = 0
        current.isUserInteractionEnabled = true
        preview.hidePreview()
    }
}

/// Resolve fonts and marker colors once per theme update for both panels.
@MainActor
private struct MonthStyle {
    let weekdayFont, dateFont, markedFont: UIFont
    let primary, secondary, disabled, inverse, range: UIColor

    init(_ theme: SXXWResolvedTheme, tint: UIColor?) {
        func digits(_ role: SXXWTextRole) -> UIFont {
            let font = theme.font(role)
            let descriptor = font.fontDescriptor.addingAttributes([.featureSettings: [[
                kCTFontFeatureTypeIdentifierKey: kNumberSpacingType,
                kCTFontFeatureSelectorIdentifierKey: kMonospacedNumbersSelector
            ]]])
            return UIFont(descriptor: descriptor, size: min(font.pointSize, 21))
        }
        let weekday = theme.font(.bodySmall)
        weekdayFont = weekday.withSize(min(weekday.pointSize, 20))
        dateFont = digits(.bodyLarge)
        markedFont = digits(.titleMedium)
        primary = theme.componentColor(.datePickerValue)
        secondary = theme.color(.contentSecondary)
        disabled = theme.color(.contentTertiary)
        inverse = theme.componentColor(.datePickerEndpointForeground)
        let fill = theme.componentColor(.datePickerRange)
        range = tint?.withAlphaComponent(fill.cgColor.alpha) ?? fill
    }
}

/// One reusable set of date buttons per visible page. Empty slots have no view or focus target.
private final class Panel: UIView {
    private(set) var page: SXXWMonthGrid.Page?
    private var rtl = false
    private var enabled = true
    private let weekdays = (0..<7).map { _ in UILabel() }
    private let buttons = (1...31).map { _ in DayButton(frame: .zero) }
    let indicator = Indicator()
    var selectedTitleColor: UIColor? {
        didSet {
            for button in buttons { button.selectedTitleColor = selectedTitleColor }
        }
    }
    var onSelect: ((Int) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        for label in weekdays {
            label.textAlignment = .center
            label.isAccessibilityElement = false
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.65
            addSubview(label)
        }
        indicator.isHidden = true
        indicator.isUserInteractionEnabled = false
        addSubview(indicator)
        for (index, button) in buttons.enumerated() {
            button.isHidden = true
            button.onActivate = { [weak self] in self?.onSelect?(index + 1) }
            addSubview(button)
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }

    func hidePreview() {
        isHidden = true
        accessibilityElementsHidden = true
        isUserInteractionEnabled = false
    }

    func setEnabled(_ value: Bool) {
        enabled = value
        guard let page else { return }
        for (button, day) in zip(buttons, page.days) {
            button.isEnabled = enabled && day.isEnabled
            button.paint()
        }
    }

    func applyTheme(_ style: MonthStyle) {
        for label in weekdays {
            label.font = style.weekdayFont
            label.textColor = style.secondary
        }
        indicator.setNeedsDisplay()
        for button in buttons { button.applyTheme(style) }
    }

    private func button(for day: Int?) -> DayButton? {
        guard let day, day > 0, day <= (page?.days.count ?? 0) else { return nil }
        return buttons[day - 1]
    }

    func show(_ value: SXXWMonthGrid.Page, motion: SXXWElementMotion? = nil, animated: Bool = false) {
        guard page != value else { return }
        let old = page
        let previous = button(for: old?.selectedDay)
        page = value
        if old?.weekdayLabels != value.weekdayLabels {
            for (label, text) in zip(weekdays, value.weekdayLabels) { label.text = text }
        }
        if old?.days != value.days {
            for (index, button) in buttons.enumerated() {
                guard value.days.indices.contains(index) else {
                    button.isHidden = true
                    button.accessibilityIdentifier = nil
                    continue
                }
                let day = value.days[index]
                if old?.days.indices.contains(index) == true && old?.days[index] == day { continue }
                button.isHidden = false
                button.configure(day, enabled: enabled)
            }
        }
        let selected = button(for: value.selectedDay)
        let rearrange = old?.month != value.month || old?.firstWeekday != value.firstWeekday
        if previous !== selected {
            previous?.isSelected = false
            previous?.paint()
            selected?.isSelected = true
            selected?.paint()
        }
        if rearrange {
            motion?.cancel("selection")
            arrange(rtl: rtl)
        } else if previous !== selected || selected?.marker != indicator.marker {
            moveIndicator(to: selected, motion: motion, animated: animated)
        }
    }

    func arrange(rtl: Bool) {
        self.rtl = rtl
        guard let page else { return }
        let width = bounds.width / 7
        func x(_ index: Int) -> CGFloat { CGFloat(rtl ? 6 - (index % 7) : index % 7) * width }
        for (index, label) in weekdays.enumerated() {
            label.frame = CGRect(x: x(index), y: 0, width: width, height: 28)
        }
        // SXXWCivilDate.weekday starts at Monday = 0. Foundation starts at Sunday = 1.
        let first = (page.month.weekday + 2 - page.firstWeekday + 7) % 7
        for index in page.days.indices {
            let slot = first + index
            buttons[index].frame = CGRect(x: x(slot), y: CGFloat(28 + 44 * (slot / 7)), width: width, height: 44)
        }
        moveIndicator(to: button(for: page.selectedDay), motion: nil, animated: false)
    }

    private func moveIndicator(to target: DayButton?, motion: SXXWElementMotion?, animated: Bool) {
        motion?.sampleNow()
        motion?.cancel("selection")
        guard let target else { indicator.isHidden = true; return }
        let start = indicator.center
        let end = target.center
        let animate = animated && !indicator.isHidden && start != end && bounds.width > 0
        indicator.isHidden = false
        indicator.bounds = target.bounds
        indicator.marker = target.marker
        guard animate, let motion else {
            indicator.center = end
            indicator.filled = true
            target.paint()
            return
        }
        motion.animate("selection", duration: 0.24) { [weak self, weak target] progress in
            guard let self, let target else { return }
            let fraction = SXXWMotionCurve.easeOut.value(progress)
            let point = CGPoint(x: SXXWMotionTiming.lerp(start.x, end.x, fraction),
                                y: SXXWMotionTiming.lerp(start.y, end.y, fraction))
            self.indicator.center = point
            // Keep every date legible while the outline passes over intervening cells.
            let filled = hypot(point.x - end.x, point.y - end.y) < 6
            if progress == 0 || self.indicator.filled != filled {
                self.indicator.filled = filled
                target.paint(filled: filled)
            }
        }
    }
}

private func hexagon(in bounds: CGRect) -> UIBezierPath {
    let radius = min(22, max(0, bounds.width / 2 - 1))
    let tips = (0..<6).map { index -> CGPoint in
        let angle = CGFloat(index) * .pi / 3
        return CGPoint(x: bounds.midX + radius * cos(angle), y: bounds.midY + radius * sin(angle))
    }
    let path = CGMutablePath()
    path.move(to: CGPoint(x: bounds.midX, y: tips[5].y))
    for index in [5, 0, 1, 2, 3, 4] {
        path.addArc(tangent1End: tips[index], tangent2End: tips[(index + 1) % 6], radius: min(5, radius / 3))
    }
    path.closeSubpath()
    return UIBezierPath(cgPath: path)
}

private final class Indicator: UIView {
    var marker = SXXWMonthGrid.Marker.none { didSet { setNeedsDisplay() } }
    var filled = true { didSet { setNeedsDisplay() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        contentMode = .redraw
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    override func tintColorDidChange() { super.tintColorDidChange(); setNeedsDisplay() }

    override func draw(_ rect: CGRect) {
        let size = min(40, max(0, bounds.width - 2))
        let circle = CGRect(x: bounds.midX - size / 2, y: bounds.midY - size / 2, width: size, height: size)
        let path = marker == .hexagon ? hexagon(in: bounds) : UIBezierPath(ovalIn: circle)
        tintColor.set()
        path.lineWidth = 1.5
        if marker == .hexagon && filled { path.fill() } else { path.stroke() }
    }
}

private final class DayButton: UIButton {
    var onActivate: (() -> Void)?
    var selectedTitleColor: UIColor? {
        didSet {
            if marker == .hexagon && isSelected { paint(filled: filled) }
        }
    }
    private(set) var marker = SXXWMonthGrid.Marker.none
    private var style: MonthStyle?
    private var filled = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        contentMode = .redraw
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.7
        addTarget(self, action: #selector(activate), for: .touchUpInside)
    }

    @objc private func activate() { _ = accessibilityActivate() }

    override func accessibilityActivate() -> Bool {
        guard isEnabled, !isHidden, superview?.isUserInteractionEnabled == true, let onActivate else { return false }
        onActivate()
        return true
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }

    func applyTheme(_ style: MonthStyle) {
        self.style = style
        updateFont()
        paint(filled: filled)
    }

    func configure(_ day: SXXWMonthGrid.Day, enabled: Bool) {
        marker = day.marker
        isEnabled = enabled && day.isEnabled
        setTitle(day.title, for: .normal)
        accessibilityIdentifier = day.accessibilityIdentifier
        accessibilityLabel = day.accessibilityLabel
        accessibilityValue = day.accessibilityValue
        updateFont()
        paint(filled: filled)
    }

    private func updateFont() {
        guard let style else { return }
        titleLabel?.font = marker == .hexagon ? style.markedFont : style.dateFont
    }

    override func tintColorDidChange() { super.tintColorDidChange(); paint(filled: filled) }

    func paint(filled: Bool = true) {
        self.filled = filled
        guard let style else { return }
        accessibilityTraits = .button
        if isSelected { accessibilityTraits.insert(.selected) }
        if !isEnabled { accessibilityTraits.insert(.notEnabled) }
        let foreground: UIColor
        if marker == .hexagon && isSelected && filled { foreground = selectedTitleColor ?? style.inverse }
        else if !isEnabled { foreground = marker == .ellipsis ? style.secondary : style.disabled }
        else { foreground = marker == .hexagon ? tintColor : style.primary }
        setTitleColor(foreground, for: .normal)
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let style else { return }
        let x = bounds.midX, y = bounds.midY + (isSelected ? 14 : 16)
        switch marker {
        case .none: break
        case .hexagon:
            guard !isSelected || !filled else { return }
            style.range.setFill()
            hexagon(in: bounds).fill()
        case .ellipsis:
            style.secondary.setFill()
            for dx: CGFloat in [-4, 0, 4] {
                UIBezierPath(ovalIn: CGRect(x: x + dx - 1, y: y - 1, width: 2, height: 2)).fill()
            }
        case .dot, .ring:
            let dot = UIBezierPath(ovalIn: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5))
            style.secondary.set()
            if marker == .dot { dot.fill() } else { dot.stroke() }
        }
    }
}
#endif
