#if canImport(UIKit)
import UIKit

/// The glyph can extend past its logical start while its label still starts at 22.
/// UIView drawing itself is clipped to its backing store, even when the parent is not.
@MainActor
private final class SXXWP1SelectionCanvas: UIView {
    var paint: ((CGRect) -> Void)?
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; isUserInteractionEnabled = false; isAccessibilityElement = false }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func draw(_ rect: CGRect) { paint?(bounds) }
}

public enum SXXWCheckboxState: String, CaseIterable, Codable {
    case unchecked, checked, mixed
    /// The reference tri-state cycle remains separate from Bool Checkbox.
    public var next: SXXWCheckboxState {
        switch self { case .unchecked: return .checked; case .checked: return .mixed; case .mixed: return .unchecked }
    }
}

/// Tri-state extension; the original Bool-valued SXXWCheckbox remains unchanged.
@MainActor
public final class SXXWMixedCheckbox: SXXWElementControl {
    public var value: SXXWCheckboxState { didSet { if value != oldValue { transition() }; updateSemantics(); refreshTheme() } }
    public var label: String { didSet { textLabel.text = label; accessibilityLabel = label; invalidateIntrinsicContentSize() } }
    public var onValueChanged: ((SXXWCheckboxState) -> Void)?
    public var mixedAccessibleValue = "Mixed" { didSet { updateSemantics() } }
    public var checkedAccessibleValue = "Checked" { didSet { updateSemantics() } }
    public var uncheckedAccessibleValue = "Unchecked" { didSet { updateSemantics() } }
    private let textLabel = UILabel()
    private let glyph = SXXWP1SelectionCanvas()
    internal private(set) var checkOpacity: CGFloat
    internal private(set) var mixedOpacity: CGFloat
    internal private(set) var markProgress: CGFloat
    internal private(set) var boxScale: CGFloat = 1
    private var colorValues: [UIColor] = [], colorTargets: [UIColor] = []
    public init(value: SXXWCheckboxState = .unchecked, label: String, theme: SXXWUIKitTheme? = nil) {
        self.value = value; self.label = label
        checkOpacity = value == .checked ? 1 : 0; mixedOpacity = value == .mixed ? 1 : 0; markProgress = value == .unchecked ? 0 : 1
        super.init(theme: theme)
        addSubview(glyph); glyph.paint = { [weak self] in self?.drawGlyph($0) }
        textLabel.text = label; textLabel.numberOfLines = 0; textLabel.isUserInteractionEnabled = false
        pin(textLabel, in: self, insets: .init(top: 8, leading: 22, bottom: 8, trailing: 0))
        isOpaque = false; accessibilityLabel = label; updateSemantics(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func transition() {
        elementMotion.sampleNow(); let check = checkOpacity,mixed = mixedOpacity,mark = markProgress,scale = boxScale,selected = value != .unchecked
        let targetCheck: CGFloat = value == .checked ? 1 : 0,targetMixed: CGFloat = value == .mixed ? 1 : 0
        let duration: TimeInterval = selected ? 0.24 : 0.22
        elementMotion.animate("mixedCheckbox",duration: duration) { [weak self] p in
            guard let self else { return }
            let values = SXXWMotionTiming.checkbox(fromMark: mark,fromScale: scale,selected: selected,elapsed: p*duration)
            self.markProgress = values.mark; self.boxScale = values.scale
            if !selected { self.checkOpacity = p < 1 ? check : 0; self.mixedOpacity = p < 1 ? mixed : 0 }
            else { self.checkOpacity = targetCheck; self.mixedOpacity = targetMixed }
            self.glyph.setNeedsDisplay()
        }
    }
    private func updateSemantics() {
        accessibilityTraits = value == .checked ? [.button,.selected] : .button
        accessibilityValue = value == .mixed ? mixedAccessibleValue : value == .checked ? checkedAccessibleValue : uncheckedAccessibleValue
    }
    public override func activate() { guard isEnabled else { return }; onValueChanged?(value.next) }
    public override var intrinsicContentSize: CGSize {
        let s = textLabel.intrinsicContentSize; return CGSize(width: max(48,s.width+22),height: max(48,s.height+16))
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        textLabel.font = t.font(.bodySmall); textLabel.adjustsFontForContentSizeCategory = true; textLabel.textColor = t.color(isEnabled ? .contentPrimary : .contentDisabled)
        let selected = value != .unchecked
        let target = isEnabled
            ? [t.componentColor(selected ? (isHovered ? .checkboxHoverFill : .checkboxFill) : (isHovered ? .checkboxHoverBackground : .checkboxBackground)),t.componentColor(selected ? (isHovered ? .checkboxHoverFill : .checkboxFill) : (isHovered ? .checkboxHoverBorder : .checkboxBorder)),t.componentColor(.checkboxMark)]
            : [t.color(.backgroundDisable),t.color(.contentDisabled),t.color(.contentDisabled)]
        if target != colorTargets {
            elementMotion.sampleNow(); let from = colorValues.isEmpty ? target : colorValues; colorTargets = target
            elementMotion.animate("mixedColors",duration: 0.12) { [weak self] p in self?.colorValues = zip(from,target).map { sxxwMixColor($0.0,$0.1,SXXWMotionCurve.standard.value(p)) }; self?.glyph.setNeedsDisplay() }
        }
        alpha = 1; invalidateIntrinsicContentSize(); glyph.setNeedsDisplay()
    }
    public override func layoutSubviews() {
        super.layoutSubviews()
        glyph.frame = CGRect(x: effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width-21 : -5,y: 0,width: 26,height: bounds.height)
        glyph.setNeedsDisplay()
    }
    private func drawGlyph(_ rect: CGRect) {
        guard colorValues.count == 3 else { return }
        let t = theme.resolve(for: traitCollection)
        let box = CGRect(x: 5,y: (rect.height-16)/2,width: 16,height: 16)
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState(); context.translateBy(x: box.midX,y: box.midY); context.scaleBy(x: boxScale,y: boxScale); context.translateBy(x: -box.midX,y: -box.midY)
        let outline = UIBezierPath(roundedRect: box,cornerRadius: t.appearance == .dark ? 4 : 2)
        colorValues[0].setFill(); outline.fill(); colorValues[1].setStroke(); outline.lineWidth = 1.2; outline.stroke()
        let points = [CGPoint(x: box.minX+3.625,y: box.minY+8),CGPoint(x: box.minX+6.6875,y: box.minY+11.0625),CGPoint(x: box.minX+12.375,y: box.minY+5.375)]
        let first = hypot(points[1].x-points[0].x,points[1].y-points[0].y),second = hypot(points[2].x-points[1].x,points[2].y-points[1].y),distance = min(first+second,14.2*0.875*markProgress)
        let check = UIBezierPath(); check.move(to: points[0]); let p = min(1,distance/first)
        check.addLine(to: CGPoint(x: SXXWMotionTiming.lerp(points[0].x,points[1].x,p),y: SXXWMotionTiming.lerp(points[0].y,points[1].y,p)))
        if distance > first { let q = min(1,(distance-first)/second); check.addLine(to: CGPoint(x: SXXWMotionTiming.lerp(points[1].x,points[2].x,q),y: SXXWMotionTiming.lerp(points[1].y,points[2].y,q))) }
        check.lineWidth = 1.4
        colorValues[2].withAlphaComponent(checkOpacity).setStroke(); check.stroke()
        let dash = UIBezierPath(); dash.move(to: CGPoint(x: box.minX+3.625,y: box.midY)); dash.addLine(to: CGPoint(x: box.minX+3.625+8.75*markProgress,y: box.midY)); dash.lineWidth = 1.4
        colorValues[2].withAlphaComponent(mixedOpacity).setStroke(); dash.stroke(); context.restoreGState()
        if isFocused && isEnabled { t.componentColor(.checkboxFocusOutline).setStroke(); let ring = UIBezierPath(roundedRect: box.insetBy(dx: -3,dy: -3),cornerRadius: t.appearance == .dark ? 7 : 5); ring.lineWidth = 2; ring.stroke() }

    }
}

@MainActor
public final class SXXWRadio: SXXWElementControl {
    public var isSelectedValue: Bool { didSet { if oldValue != isSelectedValue { animateSelection() }; updateSemantics(); refreshTheme() } }
    public var label: String { didSet { textLabel.text = label; accessibilityLabel = label; invalidateIntrinsicContentSize() } }
    public var onSelect: (() -> Void)?
    private let textLabel = UILabel()
    private let glyph = SXXWP1SelectionCanvas()
    internal private(set) var selectionFraction: CGFloat
    private var colors: [UIColor] = [], targets: [UIColor] = []
    public init(isSelected: Bool = false, label: String, theme: SXXWUIKitTheme? = nil) {
        isSelectedValue = isSelected; self.label = label; selectionFraction = isSelected ? 1 : 0
        super.init(theme: theme); isOpaque = false; textLabel.text = label; textLabel.numberOfLines = 0; textLabel.isUserInteractionEnabled = false
        addSubview(glyph); glyph.paint = { [weak self] in self?.drawGlyph($0) }
        pin(textLabel,in: self,insets: .init(top: 8,leading: 22,bottom: 8,trailing: 0)); accessibilityLabel = label; updateSemantics(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func activate() { guard isEnabled else { return }; onSelect?() }
    private func animateSelection() {
        elementMotion.sampleNow(); let from = selectionFraction, target: CGFloat = isSelectedValue ? 1 : 0
        elementMotion.animate("radio",duration: 0.12) { [weak self] p in self?.selectionFraction = SXXWMotionTiming.lerp(from,target,SXXWMotionCurve.easeOut.value(p)); self?.glyph.setNeedsDisplay() }
    }
    private func updateSemantics() { accessibilityTraits = isSelectedValue ? [.button,.selected] : .button }
    public override var intrinsicContentSize: CGSize { let s = textLabel.intrinsicContentSize; return CGSize(width: max(48,s.width+22),height: max(48,s.height+16)) }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        textLabel.font = t.font(.bodySmall); textLabel.textColor = t.color(.contentPrimary); textLabel.adjustsFontForContentSizeCategory = true
        let next = [t.componentColor(isSelectedValue ? .checkboxFill : isHovered ? .checkboxHoverBorder : .checkboxBorder),t.componentColor(.checkboxBackground),t.componentColor(.checkboxFill)]
        if next != targets { elementMotion.sampleNow(); let from = colors.isEmpty ? next : colors; targets = next
            elementMotion.animate("radioColors",duration: 0.12) { [weak self] p in self?.colors = zip(from,next).map { sxxwMixColor($0.0,$0.1,SXXWMotionCurve.standard.value(p)) }; self?.glyph.setNeedsDisplay() }
        }
        alpha = isEnabled ? 1 : 0.5; invalidateIntrinsicContentSize(); glyph.setNeedsDisplay()
    }
    public override func layoutSubviews() {
        super.layoutSubviews()
        glyph.frame = CGRect(x: effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width-21 : -5,y: 0,width: 26,height: bounds.height)
        glyph.setNeedsDisplay()
    }
    private func drawGlyph(_ rect: CGRect) {
        guard colors.count == 3 else { return }
        let circle = CGRect(x: 5,y: (rect.height-16)/2,width: 16,height: 16)
        colors[1].setFill(); UIBezierPath(ovalIn: circle).fill(); colors[0].setStroke(); let border = UIBezierPath(ovalIn: circle); border.lineWidth = 1.2; border.stroke()
        colors[2].withAlphaComponent(selectionFraction).setFill(); let inset = 8-4*selectionFraction; UIBezierPath(ovalIn: circle.insetBy(dx: inset,dy: inset)).fill()
        if isFocused && isEnabled { theme.resolve(for: traitCollection).componentColor(.checkboxFocusOutline).setStroke(); let focus = UIBezierPath(ovalIn: circle.insetBy(dx: -3,dy: -3)); focus.lineWidth = 2; focus.stroke() }
    }
}

@MainActor
public final class SXXWRadioGroup<Value: Hashable>: SXXWElementView {
    public private(set) var options: [SXXWElementOption<Value>]
    public var value: Value? { didSet { refreshTheme() } }
    public var isEnabled = true { didSet { refreshTheme() } }
    public var onValueChanged: ((Value) -> Void)?
    public var onReselect: ((Value) -> Void)?
    public var axis: NSLayoutConstraint.Axis = .vertical { didSet { stack.axis = axis; invalidateIntrinsicContentSize() } }
    private let stack = UIStackView()
    internal private(set) var radios: [SXXWRadio] = []
    public init(options: [SXXWElementOption<Value>], value: Value?, theme: SXXWUIKitTheme? = nil) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options; self.value = value; super.init(theme: theme)
        stack.axis = .vertical; stack.spacing = 0; pin(stack,in: self); accessibilityContainerType = .semanticGroup; rebuild(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public func setOptions(_ next: [SXXWElementOption<Value>]) throws {
        guard Set(next.map(\.value)).count == next.count else { throw SXXWElementError.duplicateOption }
        if next.count == options.count && zip(next,options).allSatisfy({ $0.value == $1.value && $0.title == $1.title && $0.isEnabled == $1.isEnabled }) { return }
        options = next; rebuild(); refreshTheme()
    }
    private func rebuild() {
        for r in radios { stack.removeArrangedSubview(r); r.removeFromSuperview() }
        radios = options.map { option in
            let r = SXXWRadio(isSelected: option.value == value,label: option.title,theme: theme)
            r.onSelect = { [weak self] in self?.activate(option.value) }; stack.addArrangedSubview(r); return r
        }
        isHidden = options.isEmpty; invalidateIntrinsicContentSize()
    }
    public func activate(_ requested: Value) {
        guard isEnabled, let current = options.first(where: { $0.value == requested }), current.isEnabled else { return }
        if value == requested { onReselect?(requested) } else { onValueChanged?(requested) }
    }
    /// Keyboard and accessible navigation skip disabled options, with one RTL mapping.
    public func moveSelection(_ delta: Int) {
        guard isEnabled else { return }
        let enabled = options.filter(\.isEnabled); guard !enabled.isEmpty else { return }
        let current = enabled.firstIndex(where: { $0.value == value })
        let next = current.map { ($0 + delta % enabled.count + enabled.count) % enabled.count } ?? (delta < 0 ? enabled.count-1 : 0)
        activate(enabled[next].value)
    }
    public override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if #available(iOS 13.4, *), let key = presses.first?.key?.keyCode {
            let rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
            if key == .keyboardHome || key == .keyboardEnd {
                let enabled = options.filter(\.isEnabled); if let item = key == .keyboardHome ? enabled.first : enabled.last { activate(item.value) }; return
            }
            if key == .keyboardLeftArrow || key == .keyboardRightArrow || key == .keyboardUpArrow || key == .keyboardDownArrow {
                let delta = key == .keyboardUpArrow ? -1 : key == .keyboardDownArrow ? 1 : (key == .keyboardLeftArrow ? -1 : 1)*(rtl ? -1 : 1); moveSelection(delta); return
            }
        }
        super.pressesEnded(presses,with: event)
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        for (option,r) in zip(options,radios) { r.setTheme(theme); r.prefersReducedMotion = prefersReducedMotion; r.isSelectedValue = option.value == value; r.isEnabled = isEnabled && option.isEnabled }
        invalidateIntrinsicContentSize()
    }
    public override var intrinsicContentSize: CGSize { options.isEmpty ? .zero : stack.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) }
}
#endif
