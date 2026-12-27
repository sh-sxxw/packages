#if canImport(UIKit)
import UIKit

@MainActor
public final class SXXWCheckbox: SXXWElementControl {
    public var value: Bool { didSet { if value != oldValue { animateSelection() }; updateSemantics(); setNeedsDisplay() } }
    public var label: String { didSet { textLabel.text = label; accessibilityLabel = label; invalidateIntrinsicContentSize() } }
    public var onValueChanged: ((Bool) -> Void)?
    private let textLabel = UILabel()
    internal private(set) var markProgress: CGFloat = 0
    internal private(set) var boxScale: CGFloat = 1
    private var colors: [UIColor] = []
    private var targetColors: [UIColor] = []
    private func animateSelection() {
        elementMotion.sampleNow()
        let mark = markProgress, scale = boxScale, selected = value
        let duration: TimeInterval = selected ? 0.24 : 0.22
        elementMotion.animate("check", duration: duration) { [weak self] p in
            guard let self else { return }
            let values = SXXWMotionTiming.checkbox(fromMark: mark, fromScale: scale, selected: selected, elapsed: p * duration)
            self.markProgress = values.mark; self.boxScale = values.scale; self.setNeedsDisplay()
        }
    }
    public init(value: Bool = false, label: String, theme: SXXWUIKitTheme? = nil) {
        self.value = value; self.label = label; markProgress = value ? 1 : 0
        super.init(theme: theme)
        textLabel.text = label; textLabel.numberOfLines = 0; textLabel.isUserInteractionEnabled = false
        pin(textLabel, in: self, insets: .init(top: 8, leading: 28, bottom: 8, trailing: 0))
        isOpaque = false; backgroundColor = .clear; accessibilityLabel = label
        updateSemantics(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func activate() { guard isEnabled else { return }; onValueChanged?(!value) }
    private func updateSemantics() { accessibilityTraits = value ? [.button, .selected] : .button; refreshTheme() }
    public override var intrinsicContentSize: CGSize {
        let s = textLabel.intrinsicContentSize
        return CGSize(width: max(44, s.width + 28), height: max(44, s.height + 16))
    }
    public override func applyTheme(_ resolved: SXXWResolvedTheme) {
        textLabel.font = resolved.font(.bodySmall); textLabel.textColor = resolved.color(.contentPrimary)
        textLabel.adjustsFontForContentSizeCategory = true
        let next = [resolved.componentColor(value ? (isHovered ? .checkboxHoverFill : .checkboxFill) : (isHovered ? .checkboxHoverBackground : .checkboxBackground)), resolved.componentColor(value ? .checkboxFill : (isHovered ? .checkboxHoverBorder : .checkboxBorder)), resolved.componentColor(.checkboxMark)]
        if targetColors != next {
            elementMotion.sampleNow(); let from = colors.isEmpty ? next : colors; targetColors = next
            elementMotion.animate("checkColors", duration: 0.12) { [weak self] p in
                self?.colors = zip(from, next).map { sxxwMixColor($0.0, $0.1, SXXWMotionCurve.standard.value(p)) }; self?.setNeedsDisplay()
            }
        }
        alpha = isEnabled ? 1 : 0.5; setNeedsDisplay(); invalidateIntrinsicContentSize()
    }
    public override func draw(_ rect: CGRect) {
        let t = theme.resolve(for: traitCollection)
        let rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let box = CGRect(x: rtl ? bounds.width - 20 : 2, y: (bounds.height - 16) / 2, width: 16, height: 16)
        guard colors.count == 3, let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState(); context.translateBy(x: box.midX, y: box.midY); context.scaleBy(x: boxScale, y: boxScale); context.translateBy(x: -box.midX, y: -box.midY)
        let path = UIBezierPath(roundedRect: box, cornerRadius: t.appearance == .dark ? 4 : 2)
        colors[0].setFill(); path.fill(); colors[1].setStroke(); path.lineWidth = 1.6; path.stroke()
        if markProgress > 0 {
            let points = [CGPoint(x: box.minX + 3, y: box.minY + 8), CGPoint(x: box.minX + 6.5, y: box.minY + 11.5), CGPoint(x: box.minX + 13, y: box.minY + 5)]
            let first = hypot(points[1].x-points[0].x, points[1].y-points[0].y), second = hypot(points[2].x-points[1].x, points[2].y-points[1].y)
            let distance = (first+second) * markProgress, check = UIBezierPath(); check.move(to: points[0])
            let p = min(1,distance/first); check.addLine(to: CGPoint(x: SXXWMotionTiming.lerp(points[0].x,points[1].x,p), y: SXXWMotionTiming.lerp(points[0].y,points[1].y,p)))
            if distance > first { let q = min(1,(distance-first)/second); check.addLine(to: CGPoint(x: SXXWMotionTiming.lerp(points[1].x,points[2].x,q), y: SXXWMotionTiming.lerp(points[1].y,points[2].y,q))) }
            check.lineWidth = 1.6; check.lineCapStyle = .round; check.lineJoinStyle = .round; colors[2].setStroke(); check.stroke()
        }
        context.restoreGState()
        if isFocused {
            t.componentColor(.checkboxFocusOutline).setStroke()
            let focus = UIBezierPath(roundedRect: box.insetBy(dx: -3, dy: -3), cornerRadius: 6); focus.lineWidth = 2; focus.stroke()
        }
    }
}

public enum SXXWSwitchSize { case small, medium }
/// Controlled switch: a 44pt hit region surrounds an unscaled 28×16 or 40×24 track.
@MainActor
public final class SXXWSwitch: SXXWElementControl {
    public var value: Bool { didSet { accessibilityValue = value ? onAccessibilityValue : offAccessibilityValue; if value != oldValue { animateThumb() }; refreshTheme(); setNeedsDisplay() } }
    public var size: SXXWSwitchSize { didSet { if size != oldValue { elementMotion.cancel("thumb"); thumbPosition = value ? 1 : 0; thumbWidth = size == .small ? 12 : 18 }; invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    public var onValueChanged: ((Bool) -> Void)?
    internal private(set) var thumbPosition: CGFloat = 0
    internal private(set) var thumbWidth: CGFloat = 18
    private var colors: [UIColor] = [], targetColors: [UIColor] = []
    private var mountedOnce = false
    private func animateThumb() {
        elementMotion.sampleNow(); let position = thumbPosition, width = thumbWidth, selected = value, small = size == .small
        elementMotion.animate("thumb", duration: 0.22) { [weak self] p in
            let values = SXXWMotionTiming.switchThumb(fromPosition: position, fromWidth: width, selected: selected, small: small, fraction: p)
            self?.thumbPosition = values.position; self?.thumbWidth = values.width; self?.setNeedsDisplay()
        }
    }
    public override func didMoveToWindow() { super.didMoveToWindow(); if window != nil && !mountedOnce { mountedOnce = true; animateThumb() } }
    public var onAccessibilityValue: String = "On" { didSet { accessibilityValue = value ? onAccessibilityValue : offAccessibilityValue } }
    public var offAccessibilityValue: String = "Off" { didSet { accessibilityValue = value ? onAccessibilityValue : offAccessibilityValue } }
    public init(value: Bool = false, size: SXXWSwitchSize = .medium, accessibleName: String, theme: SXXWUIKitTheme? = nil) {
        self.value = value; self.size = size; thumbPosition = value ? 1 : 0; thumbWidth = size == .small ? 12 : 18
        super.init(theme: theme)
        accessibilityLabel = accessibleName; accessibilityTraits = .button
        accessibilityValue = value ? onAccessibilityValue : offAccessibilityValue
        isOpaque = false; refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override var intrinsicContentSize: CGSize { CGSize(width: 48, height: 44) }
    public override func activate() { guard isEnabled else { return }; onValueChanged?(!value) }
    public override func applyTheme(_ resolved: SXXWResolvedTheme) {
        let next = [resolved.componentColor(value ? (isHovered ? .switchOnHoverTrack : .switchOnTrack) : .switchOffTrack), resolved.componentColor(value ? .switchOnOutline : .switchOffOutline), resolved.componentColor(value ? .switchOnThumb : (isHovered ? .switchOffHoverThumb : .switchOffThumb))]
        if targetColors != next {
            elementMotion.sampleNow(); let from = colors.isEmpty ? next : colors; targetColors = next
            elementMotion.animate("switchColors", duration: 0.12) { [weak self] p in self?.colors = zip(from,next).map { sxxwMixColor($0.0,$0.1,SXXWMotionCurve.standard.value(p)) }; self?.setNeedsDisplay() }
        }
        alpha = isEnabled ? 1 : 0.5; setNeedsDisplay()
    }
    public override func draw(_ rect: CGRect) {
        let t = theme.resolve(for: traitCollection)
        let small = size == .small, width: CGFloat = small ? 28 : 40, height: CGFloat = small ? 16 : 24
        let diameter: CGFloat = small ? 12 : 18, inset: CGFloat = small ? 2 : 3
        let track = CGRect(x: (bounds.width - width) / 2, y: (bounds.height - height) / 2, width: width, height: height)
        guard colors.count == 3 else { return }
        colors[0].setFill()
        UIBezierPath(roundedRect: track, cornerRadius: height / 2).fill()
        colors[1].setStroke()
        UIBezierPath(roundedRect: track.insetBy(dx: 0.5, dy: 0.5), cornerRadius: height / 2).stroke()
        let thumb = CGRect(x: track.minX + inset + (small ? 12 : 16) * thumbPosition, y: track.minY + inset, width: thumbWidth, height: diameter)
        colors[2].setFill()
        UIBezierPath(ovalIn: thumb).fill()
        if isFocused {
            t.componentColor(.switchFocusOutline).setStroke(); let ring = UIBezierPath(roundedRect: track.insetBy(dx: -3, dy: -3), cornerRadius: height / 2 + 3); ring.lineWidth = 2; ring.stroke()
        }
    }
}

public enum SXXWSegmentedSize { case small, medium }

/// Generic values are retained, never converted to indices or title strings.
@MainActor
open class SXXWSegmented<Value: Hashable>: SXXWElementView {
    public private(set) var options: [SXXWElementOption<Value>]
    public var value: Value? { didSet { refreshTheme() } }
    public var variant: SXXWSegmentedVariant { didSet { refreshTheme() } }
    public var size: SXXWSegmentedSize { didSet { refreshTheme() } }
    public var isEnabled = true { didSet { refreshTheme() } }
    public var onValueChanged: ((Value) -> Void)?
    public var onReselect: ((Value) -> Void)?
    private let track = UIView()
    private let indicator = UIView()
    internal private(set) var indicatorFrame: CGRect?
    private var indicatorTarget: CGRect?
    internal let stack = UIStackView()
    internal var buttons: [SXXWButton] = []
    // Preserve the designated initializer overridden by existing subclasses.
    public init(options: [SXXWElementOption<Value>], value: Value?, variant: SXXWSegmentedVariant = .brand,
                size: SXXWSegmentedSize = .small, theme: SXXWUIKitTheme) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options; self.value = value; self.variant = variant; self.size = size
        super.init(theme: theme)
        configureSegments()
    }

    public init(options: [SXXWElementOption<Value>], value: Value?, variant: SXXWSegmentedVariant = .brand,
                size: SXXWSegmentedSize = .small, theme: SXXWUIKitTheme? = nil) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options; self.value = value; self.variant = variant; self.size = size
        super.init(theme: theme)
        configureSegments()
    }

    private func configureSegments() {
        track.isUserInteractionEnabled = false; addSubview(track)
        indicator.isUserInteractionEnabled = false; indicator.layer.cornerRadius = 6; addSubview(indicator)
        stack.axis = .horizontal; stack.distribution = .fill; stack.spacing = 0
        pin(stack, in: self, insets: .init(top: 2, leading: 2, bottom: 2, trailing: 2))
        buildOptions(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public func setOptions(_ items: [SXXWElementOption<Value>]) throws {
        guard Set(items.map(\.value)).count == items.count else { throw SXXWElementError.duplicateOption }
        if options.count == items.count && zip(options, items).allSatisfy({ $0.value == $1.value && $0.title == $1.title && $0.isEnabled == $1.isEnabled && $0.image == $1.image }) { return }
        options = items; buildOptions(); refreshTheme()
    }
    private func buildOptions() {
        for button in buttons { stack.removeArrangedSubview(button); button.removeFromSuperview() }
        buttons = options.map { option in
            let b = SXXWButton(option.title, image: option.image, variant: .text, size: .small, theme: theme)
            b.isEnabled = option.isEnabled; b.styleTransitionDuration = 0.12; b.styleTransitionCurve = .standard
            b.onPress = { [weak self] in self?.activate(option.value) }
            b.recipe = { [weak self] t, button in
                guard let self else { return }
                let selected = option.value == self.value
                button.accessibilityTraits = selected ? [.button, .selected] : .button
                let foreground: SXXWComponentColorToken = self.variant == .brand ? .segmentedBrandForeground : self.variant == .neutral ? .segmentedNeutralForeground : .segmentedGhostForeground
                let enabled = self.isEnabled && option.isEnabled
                let highlighted = enabled && !selected && button.isHovered
                button.visualBackgroundColor = highlighted ? t.componentColor(.segmentedHoverBackground) : .clear
                let hover: SXXWComponentColorToken = self.variant == .ghost ? .segmentedGhostHoverForeground : .segmentedHoverForeground
                button.setContentForeground(t.componentColor(!enabled ? .segmentedDisabled : highlighted ? hover : selected ? foreground : .segmentedInactive))
                button.layer.cornerRadius = 6
                let weight = t.configuration.overrides(for: t.appearance).scalars["typography.labelMedium.weight"] ?? (try! t.scalar("font.weight.heading"))
                let local = try! SXXWThemeOverrides(scalars: ["typography.labelMedium.weight": weight])
                button.titleLabel.font = try! self.theme.resolve(for: button.traitCollection, local: local).font(.labelMedium)
            }
            stack.addArrangedSubview(b); return b
        }
        isHidden = options.isEmpty; invalidateIntrinsicContentSize()
    }
    public func activate(_ requested: Value) {
        guard isEnabled, let option = options.first(where: { $0.value == requested }), option.isEnabled else { return }
        if value == requested { onReselect?(requested) } else { onValueChanged?(requested) }
    }
    open override func applyTheme(_ t: SXXWResolvedTheme) {
        backgroundColor = .clear; track.backgroundColor = variant == .ghost ? .clear : t.componentColor(.segmentedTrack)
        track.layer.cornerRadius = t.appearance == .dark ? 8 : 6
        sxxwWithoutLayerActions { track.layer.borderWidth = 1; track.layer.borderColor = (variant == .ghost ? UIColor.clear : t.componentColor(.segmentedOutline)).cgColor }
        let fill: SXXWComponentColorToken = variant == .brand ? .segmentedBrandFill : variant == .neutral ? .segmentedNeutralFill : .segmentedGhostFill
        indicator.backgroundColor = t.componentColor(fill); indicator.layer.borderWidth = variant == .brand ? 0 : 1; indicator.layer.borderColor = t.componentColor(.segmentedIndicatorOutline).cgColor
        stack.distribution = size == .small ? .fill : .fillEqually
        for (option, button) in zip(options, buttons) {
            button.visualHeightOverride = size == .small ? 24 : (variant == .ghost ? 32 : 28)
            button.horizontalPaddingOverride = size == .small ? 8 : 0
            button.setTheme(theme); button.size = .small
            button.isEnabled = isEnabled && option.isEnabled
            button.refreshTheme()
        }
        invalidateIntrinsicContentSize(); setNeedsLayout()
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let height: CGFloat = size == .small ? (variant == .ghost ? 24 : 28) : 32
        track.frame = CGRect(x: 0, y: (bounds.height - height) / 2, width: bounds.width, height: height)
        stack.layoutIfNeeded()
        guard let index = options.firstIndex(where: { $0.value == value }), buttons.indices.contains(index) else {
            elementMotion.cancel("indicator"); indicator.isHidden = true; indicatorFrame = nil; indicatorTarget = nil; return
        }
        let button = buttons[index]; button.layoutIfNeeded()
        let target = button.convert(button.visualFrame, to: self)
        indicator.isHidden = false
        if target != indicatorTarget {
            elementMotion.sampleNow(); let from = indicatorFrame ?? target; indicatorTarget = target
            elementMotion.animate("indicator", duration: 0.22) { [weak self] p in
                let rect = SXXWMotionTiming.rect(from: from, to: target, fraction: p)
                self?.indicatorFrame = rect; self?.indicator.frame = rect
            }
        }
    }
    open override var intrinsicContentSize: CGSize {
        guard !options.isEmpty else { return .zero }
        let s = stack.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        return CGSize(width: s.width + 4, height: max(44, s.height + 4))
    }
}
#endif
