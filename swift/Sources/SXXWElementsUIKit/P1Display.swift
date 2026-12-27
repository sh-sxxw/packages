#if canImport(UIKit)
import UIKit

/// Manually drawn leaves have no internal constraint graph from which UIKit can
/// infer their own intrinsic size. Both fitting entry points must preserve it.
@MainActor internal func sxxwP1LeafFittingSize(_ natural: CGSize,target: CGSize,horizontal: UILayoutPriority = .fittingSizeLevel,vertical: UILayoutPriority = .fittingSizeLevel) -> CGSize {
    var result = natural
    if horizontal == .required && target.width.isFinite && target.width >= 0 { result.width = target.width }
    if vertical == .required && target.height.isFinite && target.height >= 0 { result.height = target.height }
    return result
}

public enum SXXWProgressShape { case linear, circular }
public enum SXXWP1ValueError: Error, Equatable { case nonFiniteValue, invalidRange, invalidStep }

/// Nil is indeterminate; finite fractions are visually clamped and never emit
/// business completion. The original circular SXXWProgress API remains intact.
@MainActor
public final class SXXWValueProgress: SXXWElementView {
    public private(set) var value: Double?
    public var shape: SXXWProgressShape { didSet { if oldValue != shape { elementMotion.cancel("progressIndeterminate"); updateClock() }; invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    public var isActive = true { didSet { updateClock() } }
    public var diameter: CGFloat = 24 { didSet { precondition(diameter.isFinite && diameter > 0); invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    internal private(set) var presentedValue: CGFloat
    internal private(set) var phase: CGFloat = 0
    public init(value: Double? = nil,shape: SXXWProgressShape = .linear,accessibleName: String,theme: SXXWUIKitTheme? = nil) throws {
        if let value, !value.isFinite { throw SXXWP1ValueError.nonFiniteValue }
        self.value = value.map { min(1,max(0,$0)) }; self.shape = shape; presentedValue = CGFloat(self.value ?? 0)
        super.init(theme: theme); isOpaque = false; isAccessibilityElement = true; accessibilityLabel = accessibleName
        elementMotion.onAvailabilityChanged = { [weak self] in self?.updateClock() }; updateSemantics(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public func setValue(_ next: Double?) throws {
        if let next, !next.isFinite { throw SXXWP1ValueError.nonFiniteValue }
        let normalized = next.map { min(1,max(0,$0)) }; guard normalized != value else { return }
        elementMotion.sampleNow(); let from = presentedValue; value = normalized; updateSemantics()
        if let normalized {
            elementMotion.cancel("progressIndeterminate")
            elementMotion.animate("progressValue",duration: 0.16) { [weak self] p in self?.presentedValue = SXXWMotionTiming.lerp(from,CGFloat(normalized),SXXWMotionCurve.standard.value(p)); self?.setNeedsDisplay() }
        } else { elementMotion.cancel("progressValue"); updateClock() }
    }
    private func updateSemantics() { accessibilityValue = value.map { "\(Int(($0*100).rounded()))%" }; accessibilityTraits = value == nil ? .updatesFrequently : [] }
    private func updateClock() {
        guard value == nil, isActive, elementMotion.canAnimate else { elementMotion.cancel("progressIndeterminate"); phase = 0; setNeedsDisplay(); return }
        if !elementMotion.contains("progressIndeterminate") { elementMotion.animate("progressIndeterminate",duration: shape == .circular ? 1 : 1.4,repeats: true) { [weak self] p in self?.phase = p; self?.setNeedsDisplay() } }
    }
    public override func didMoveToWindow() { super.didMoveToWindow(); updateClock() }
    public override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize,withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,verticalFittingPriority: UILayoutPriority) -> CGSize {
        sxxwP1LeafFittingSize(intrinsicContentSize,target: targetSize,horizontal: horizontalFittingPriority,vertical: verticalFittingPriority)
    }
    public override var intrinsicContentSize: CGSize { shape == .linear ? CGSize(width: 160,height: 4) : CGSize(width: diameter,height: diameter) }
    public override func applyTheme(_ t: SXXWResolvedTheme) { setNeedsDisplay(); updateClock() }
    public override func draw(_ rect: CGRect) {
        let t = theme.resolve(for: traitCollection)
        t.color(.borderPrimary).setStroke(); t.color(.borderPrimary).setFill()
        if shape == .linear {
            let track = CGRect(x: 0,y: (bounds.height-4)/2,width: bounds.width,height: 4)
            UIBezierPath(roundedRect: track,cornerRadius: 2).fill(); t.color(.brandDefault).setFill()
            let fill: CGRect
            if value != nil { fill = CGRect(x: effectiveUserInterfaceLayoutDirection == .rightToLeft ? track.maxX-track.width*presentedValue : track.minX,y: track.minY,width: track.width*presentedValue,height: 4) }
            else if elementMotion.canAnimate && isActive { let x = (phase*1.3-0.3)*track.width; fill = CGRect(x: max(0,x),y: track.minY,width: max(0,min(track.width,x+track.width*0.3)-max(0,x)),height: 4) }
            else { fill = CGRect(x: track.minX,y: track.minY,width: track.width*0.3,height: 4) }
            UIBezierPath(roundedRect: fill,cornerRadius: 2).fill()
        } else {
            let radius = max(0,min(bounds.width,bounds.height)/2-2), center = CGPoint(x: bounds.midX,y: bounds.midY)
            let track = UIBezierPath(arcCenter: center,radius: radius,startAngle: -.pi/2,endAngle: .pi*1.5,clockwise: true); track.lineWidth = 2.4; track.stroke()
            let start = value == nil ? phase*2 * .pi - .pi/2 : -.pi/2, fraction: CGFloat = value == nil ? 0.75 : presentedValue
            let arc = UIBezierPath(arcCenter: center,radius: radius,startAngle: start,endAngle: start+fraction*2 * .pi,clockwise: true); arc.lineWidth = 2.4; arc.lineCapStyle = .round; t.color(.brandDefault).setStroke(); arc.stroke()
        }
    }
}

public enum SXXWNotificationBadgeMode { case count, dot }

@MainActor
public final class SXXWCountBadge: SXXWElementView {
    public let label = UILabel()
    public var count: Int { didSet { precondition(count >= 0); updateContent() } }
    public var cap: Int { didSet { precondition(cap > 0); updateContent() } }
    public var showsZero = false { didSet { updateContent() } }
    public var mode: SXXWNotificationBadgeMode { didSet { updateContent() } }
    public var accessibleName: String { didSet { precondition(!accessibleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty); accessibilityLabel = accessibleName } }
    public init(count: Int = 0,cap: Int = 99,mode: SXXWNotificationBadgeMode = .count,accessibleName: String,theme: SXXWUIKitTheme? = nil) {
        precondition(count >= 0 && cap > 0 && !accessibleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        self.count = count; self.cap = cap; self.mode = mode; self.accessibleName = accessibleName
        super.init(theme: theme); isUserInteractionEnabled = false; isAccessibilityElement = true
        label.textAlignment = .center; label.adjustsFontForContentSizeCategory = true; addSubview(label); accessibilityLabel = accessibleName; updateContent(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateContent() {
        label.text = count > cap ? "\(cap)+" : "\(count)"; label.isHidden = mode == .dot
        isHidden = mode == .count && count == 0 && !showsZero
        accessibilityValue = mode == .count ? String(count) : nil
        invalidateIntrinsicContentSize(); setNeedsLayout()
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) { backgroundColor = t.color(.brandDefault); label.textColor = t.color(.contentInverse); label.font = t.font(.labelMedium); invalidateIntrinsicContentSize(); setNeedsLayout() }
    public override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize,withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,verticalFittingPriority: UILayoutPriority) -> CGSize {
        sxxwP1LeafFittingSize(intrinsicContentSize,target: targetSize,horizontal: horizontalFittingPriority,vertical: verticalFittingPriority)
    }
    public override var intrinsicContentSize: CGSize {
        guard !isHidden else { return .zero }
        if mode == .dot { return CGSize(width: 8,height: 8) }
        let size = label.intrinsicContentSize, height = max(18,size.height+2); return CGSize(width: max(height,size.width+8),height: height)
    }
    public override func layoutSubviews() { super.layoutSubviews(); layer.cornerRadius = min(bounds.width,bounds.height)/2; label.frame = bounds.insetBy(dx: 4,dy: 1) }
}
#endif
