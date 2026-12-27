#if canImport(UIKit)
import UIKit

@MainActor
private final class SXXWSliderCanvas: UIView {
    var paint: (() -> Void)?
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; isUserInteractionEnabled = false; isAccessibilityElement = false }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func draw(_ rect: CGRect) { paint?() }
}

public struct SXXWSliderConfiguration: Equatable {
    private static let largestExactGridIndex = 9_007_199_254_740_991.0
    public let minimum: Double, maximum: Double, step: Double?
    public init(minimum: Double = 0,maximum: Double = 100,step: Double? = nil) throws {
        guard minimum.isFinite && maximum.isFinite && minimum < maximum && (maximum-minimum).isFinite else { throw SXXWP1ValueError.invalidRange }
        if let step, !step.isFinite || step <= 0 { throw SXXWP1ValueError.invalidStep }
        self.minimum = minimum; self.maximum = maximum; self.step = step
    }
    public func normalized(_ value: Double) throws -> Double {
        guard value.isFinite else { throw SXXWP1ValueError.nonFiniteValue }
        let value = bounded(value)
        guard let step, value > minimum, value < maximum else { return value }
        let index = floor((value-minimum)/step)
        var lower: Double
        var upper: Double
        if index >= Self.largestExactGridIndex {
            let remainder = gridRemainder(value, step: step)
            lower = bounded(value-remainder)
            upper = bounded(value+(step-remainder))
        } else {
            lower = gridValue(index, step: step)
            upper = gridValue(index+1, step: step)
            // Rounding the quotient can place a candidate on the wrong side.
            if lower > value {
                upper = lower
                lower = gridValue(index-1, step: step)
            } else if upper < value {
                lower = upper
                upper = gridValue(index+2, step: step)
            }
        }
        if value == lower || value == upper || lower == upper { return value }
        let tolerance = min((upper-lower)*1e-9,4*Double.ulpOfOne*max(1,abs(lower),abs(upper)))
        return value-lower+tolerance < upper-value ? lower : upper
    }
    internal func fraction(_ value: Double) -> CGFloat {
        let value = min(maximum,max(minimum,value))
        let span = maximum-minimum
        return CGFloat(span.isFinite ? (value-minimum)/span : (value/2-minimum/2)/(maximum/2-minimum/2))
    }
    internal func value(at fraction: CGFloat) -> Double {
        let p = Double(min(1,max(0,fraction))); return minimum*(1-p)+maximum*p
    }
    internal func adjacent(_ value: Double,direction: Int) -> Double {
        let current = (try? normalized(value)) ?? minimum
        guard direction != 0 else { return current }
        let forward = direction > 0
        guard forward ? current < maximum : current > minimum else { return current }
        let representableNeighbor = bounded(forward ? current.nextUp : current.nextDown)
        guard let step else {
            let delta = (maximum-minimum)/100
            let next = current + (forward ? delta : -delta)
            return next == current ? representableNeighbor : bounded(next)
        }

        let quotient = (current-minimum)/step
        if quotient >= Self.largestExactGridIndex {
            let remainder = gridRemainder(current, step: step)
            let delta = forward ? step-remainder : -(remainder == 0 ? step : remainder)
            let candidate = current+delta
            if candidate != current { return bounded(candidate) }
            // A grid point can round to the current value. Advance one whole
            // grid interval before falling back for sub-ULP steps.
            let next = current + (delta + (forward ? step : -step))
            return next == current ? representableNeighbor : bounded(next)
        }

        let index = floor(quotient)
        let lower = gridValue(index, step: step), upper = gridValue(index+1, step: step)
        // Compare reconstructed values, including the endpoint, so a short
        // final gap and arithmetic error at an exact grid point stay distinct.
        if forward {
            if lower > current { return lower }
            if upper > current { return upper }
            let next = gridValue(index+2, step: step)
            return next > current ? next : representableNeighbor
        }
        if upper < current { return upper }
        if lower < current { return lower }
        let next = gridValue(index-1, step: step)
        return next < current ? next : representableNeighbor
    }

    private func gridValue(_ index: Double, step: Double) -> Double {
        bounded(minimum.addingProduct(index,step))
    }

    private func gridRemainder(_ value: Double, step: Double) -> Double {
        // Reduce the operands first so cancellation across a large interval
        // cannot erase the local offset to the nearest grid points.
        let offset = value.truncatingRemainder(dividingBy: step) - minimum.truncatingRemainder(dividingBy: step)
        let remainder = offset.truncatingRemainder(dividingBy: step)
        return remainder < 0 ? remainder+step : remainder
    }

    private func bounded(_ value: Double) -> Double {
        min(maximum,max(minimum,value))
    }
}

/// Controlled numeric input. Only the current pointer gesture may preview a
/// value; release/cancel reconciles the latest authoritative host value.
@MainActor
public final class SXXWSlider: SXXWElementControl {
    public private(set) var configuration: SXXWSliderConfiguration
    public private(set) var value: Double
    public var onStart: ((Double) -> Void)?
    public var onValueChanged: ((Double) -> Void)?
    public var onEnd: ((Double) -> Void)?
    public var onCancel: ((Double) -> Void)?
    public var labels: [String] = [] { didSet { rebuildLabels(); invalidateIntrinsicContentSize() } }
    public var showsStops = true { didSet { setNeedsDisplay() } }
    public var isActive = true { didSet { if !isActive { stopSilently() } } }
    public override var isEnabled: Bool { didSet { if !isEnabled { stopSilently() }; refreshTheme() } }
    public var effectiveValue: Double { (try? configuration.normalized(value)) ?? configuration.minimum }
    internal private(set) var presentedFraction: CGFloat
    internal private(set) var thumbScale: CGFloat = 1
    internal private(set) var isUserTracking = false
    private var gestureGeneration: UInt64 = 0
    private var draggingThumb = false
    private var previewValue: Double?
    private var lastProposal: Double?
    private var beginPoint = CGPoint.zero
    private var thumbMovedHorizontally = false
    private var labelButtons: [UILabel] = []
    private let glyph = SXXWSliderCanvas()
    private var colors: [UIColor] = [], targets: [UIColor] = []
    private var backgroundToken: NSObjectProtocol?
    public init(value: Double = 0,configuration: SXXWSliderConfiguration = try! .init(),accessibleName: String,theme: SXXWUIKitTheme? = nil) throws {
        let normalized = try configuration.normalized(value); self.value = value; self.configuration = configuration; presentedFraction = configuration.fraction(normalized)
        super.init(theme: theme); isOpaque = false; accessibilityLabel = accessibleName; accessibilityTraits = .adjustable
        addSubview(glyph); glyph.paint = { [weak self] in self?.drawGlyph() }
        backgroundToken = NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification,object: nil,queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.stopSilently() } }
        refreshTheme(); updateSemantics()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    deinit { if let backgroundToken { NotificationCenter.default.removeObserver(backgroundToken) } }
    public func setValue(_ next: Double) throws {
        _ = try configuration.normalized(next); guard next != value else { return }; value = next
        if !isUserTracking { move(to: effectiveValue,direct: false) }; updateSemantics()
    }
    public func setConfiguration(_ next: SXXWSliderConfiguration) {
        guard next != configuration else { return }; stopSilently(); configuration = next; move(to: effectiveValue,direct: false); updateSemantics()
    }
    private func move(to value: Double,direct: Bool) {
        elementMotion.sampleNow(); let from = presentedFraction, to = configuration.fraction(value)
        elementMotion.animate("sliderPosition",duration: direct || !isActive || !isEnabled ? 0 : 0.16) { [weak self] p in self?.presentedFraction = SXXWMotionTiming.lerp(from,to,SXXWMotionCurve.standard.value(p)); self?.setNeedsDisplay() }
    }
    private func updateScale() {
        elementMotion.sampleNow(); let from = thumbScale, to: CGFloat = !isActive || !isEnabled ? 1 : isUserTracking ? 1.2 : isHovered ? 1.15 : 1
        elementMotion.animate("sliderScale",duration: !isActive || !isEnabled ? 0 : 0.12) { [weak self] p in self?.thumbScale = SXXWMotionTiming.lerp(from,to,SXXWMotionCurve.standard.value(p)); self?.setNeedsDisplay() }
    }
    private func updateSemantics() { accessibilityValue = String(previewValue ?? effectiveValue) }
    private func pointerValue(_ point: CGPoint) -> Double {
        let ratio = (point.x-5)/max(1,bounds.width-10), fraction = effectiveUserInterfaceLayoutDirection == .rightToLeft ? 1-ratio : ratio
        return (try? configuration.normalized(configuration.value(at: fraction))) ?? effectiveValue
    }
    internal func beginUserInteraction(at point: CGPoint) -> Bool {
        guard isEnabled && isActive && !isUserTracking else { return false }
        gestureGeneration &+= 1; let generation = gestureGeneration
        isUserTracking = true; beginPoint = point; previewValue = effectiveValue; lastProposal = effectiveValue
        thumbMovedHorizontally = false
        let fraction = effectiveUserInterfaceLayoutDirection == .rightToLeft ? 1-presentedFraction : presentedFraction
        draggingThumb = abs(point.x-(5+(bounds.width-10)*fraction)) <= 20
        onStart?(effectiveValue)
        guard generation == gestureGeneration && isUserTracking else { return false }
        updateScale(); return true
    }
    internal func continueUserInteraction(at point: CGPoint) {
        guard isUserTracking && draggingThumb else { return }
        if point.x != beginPoint.x { thumbMovedHorizontally = true }
        propose(pointerValue(point),direct: true)
    }
    private func propose(_ next: Double,direct: Bool) {
        guard isEnabled && isActive else { return }
        previewValue = next; move(to: next,direct: direct)
        if next != lastProposal { lastProposal = next; onValueChanged?(next) }; updateSemantics()
    }
    internal func endUserInteraction(at point: CGPoint?,cancelled: Bool = false) {
        guard isUserTracking else { return }; let generation = gestureGeneration
        if !cancelled {
            let movedAtRelease = point.map { thumbMovedHorizontally || $0.x != beginPoint.x } ?? false
            // Preserve stationary thumb presses, and resample every real drag using the current track.
            if !draggingThumb || movedAtRelease {
                propose(pointerValue(point ?? beginPoint),direct: draggingThumb)
            }
        }
        guard generation == gestureGeneration && isUserTracking else { return }
        let last = previewValue ?? effectiveValue
        isUserTracking = false; previewValue = nil; lastProposal = nil
        if cancelled { onCancel?(last) } else { onEnd?(last) }
        guard generation == gestureGeneration && !isUserTracking else { return }
        move(to: effectiveValue,direct: false); updateScale(); updateSemantics()
    }
    private func stopSilently() {
        gestureGeneration &+= 1; isUserTracking = false; previewValue = nil; lastProposal = nil
        elementMotion.cancel("sliderPosition"); elementMotion.cancel("sliderScale")
        move(to: effectiveValue,direct: true); thumbScale = 1; setNeedsDisplay(); updateSemantics()
    }
    public override func beginTracking(_ touch: UITouch,with event: UIEvent?) -> Bool { beginUserInteraction(at: touch.location(in: self)) }
    public override func continueTracking(_ touch: UITouch,with event: UIEvent?) -> Bool { continueUserInteraction(at: touch.location(in: self)); return isUserTracking }
    public override func endTracking(_ touch: UITouch?,with event: UIEvent?) { endUserInteraction(at: touch?.location(in: self)) }
    public override func cancelTracking(with event: UIEvent?) { endUserInteraction(at: nil,cancelled: true) }
    public override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { stopSilently() } }
    public override func accessibilityIncrement() { keyboardStep(1) }
    public override func accessibilityDecrement() { keyboardStep(-1) }
    private func keyboardStep(_ direction: Int,endpoint: Double? = nil) {
        // Keep one active gesture even if a pointer callback invokes an accessibility action.
        guard isEnabled && isActive && !isUserTracking else { return }
        let old = effectiveValue, next = endpoint ?? configuration.adjacent(old,direction: direction)
        gestureGeneration &+= 1; let generation = gestureGeneration
        onStart?(old); guard generation == gestureGeneration && isActive && isEnabled else { return }
        if next != old { onValueChanged?(next) }
        guard generation == gestureGeneration && isActive && isEnabled else { return }
        onEnd?(next)
        guard generation == gestureGeneration else { return }
        move(to: effectiveValue,direct: false); updateSemantics()
    }
    public override func pressesEnded(_ presses: Set<UIPress>,with event: UIPressesEvent?) {
        if #available(iOS 13.4, *), let key = presses.first?.key?.keyCode {
            let rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
            if key == .keyboardLeftArrow || key == .keyboardRightArrow { keyboardStep((key == .keyboardLeftArrow ? -1 : 1)*(rtl ? -1 : 1)); return }
            if key == .keyboardUpArrow || key == .keyboardDownArrow { keyboardStep(key == .keyboardUpArrow ? 1 : -1); return }
            if key == .keyboardHome || key == .keyboardEnd { keyboardStep(1,endpoint: key == .keyboardHome ? configuration.minimum : configuration.maximum); return }
        }
        super.pressesEnded(presses,with: event)
    }
    private func rebuildLabels() {
        labelButtons.forEach { $0.removeFromSuperview() }
        labelButtons = labels.map { title in
            let label = UILabel(); label.text = title; label.textAlignment = .center
            label.isUserInteractionEnabled = false; label.isAccessibilityElement = false
            addSubview(label); return label
        }; refreshTheme(); setNeedsLayout()
    }
    public override func layoutSubviews() {
        super.layoutSubviews()
        glyph.frame = CGRect(x: -16,y: 0,width: bounds.width+32,height: bounds.height); glyph.setNeedsDisplay()
        for (index,label) in labelButtons.enumerated() {
            let x = labelButtons.count <= 1 ? 0 : CGFloat(index)/CGFloat(labelButtons.count-1)*bounds.width
            let width = label.intrinsicContentSize.width
            label.frame = CGRect(x: min(max(0,x-width/2),max(0,bounds.width-width)),y: 33,width: width,height: max(12,label.intrinsicContentSize.height))
        }
    }
    public override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize,withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,verticalFittingPriority: UILayoutPriority) -> CGSize {
        sxxwP1LeafFittingSize(intrinsicContentSize,target: targetSize,horizontal: horizontalFittingPriority,vertical: verticalFittingPriority)
    }
    public override var intrinsicContentSize: CGSize {
        CGSize(width: 240,height: labels.isEmpty ? 44 : max(46,33+(labelButtons.map { $0.intrinsicContentSize.height }.max() ?? 12)))
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        let interactive = isEnabled && isActive && (isHovered || isUserTracking)
        let next = [t.componentColor(.sliderTrack),t.componentColor(.sliderProgressStart),t.componentColor(.sliderProgressEnd),t.componentColor(t.appearance == .dark && interactive ? .sliderThumbHover : .sliderThumb),t.componentColor(.sliderHalo)]
        if next != targets { elementMotion.sampleNow(); let from = colors.isEmpty ? next : colors; targets = next; elementMotion.animate("sliderColors",duration: 0.12) { [weak self] p in self?.colors = zip(from,next).map { sxxwMixColor($0.0,$0.1,SXXWMotionCurve.standard.value(p)) }; self?.setNeedsDisplay() } }
        for label in labelButtons { label.font = sxxwP1Font(t,.bodySmall,size: 12); label.adjustsFontForContentSizeCategory = true; label.textColor = t.componentColor(.sliderLabel) }
        alpha = isEnabled ? 1 : 0.5; updateScale(); invalidateIntrinsicContentSize(); setNeedsDisplay()
    }
    public override func setNeedsDisplay() { super.setNeedsDisplay(); glyph.setNeedsDisplay() }
    private func drawGlyph() {
        guard colors.count == 5 else { return }
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState(); context.translateBy(x: 16,y: 0); defer { context.restoreGState() }
        let y: CGFloat = 20, width = max(0,bounds.width-10), rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let fraction = rtl ? 1-presentedFraction : presentedFraction, x = 5+width*fraction
        colors[0].setFill(); UIBezierPath(roundedRect: CGRect(x: 5,y: y-1,width: width,height: 2),cornerRadius: 1).fill()
        let fill = CGRect(x: rtl ? x : 5,y: y-1,width: width*presentedFraction,height: 2)
        if let context = UIGraphicsGetCurrentContext(),let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),colors: [colors[1].cgColor,colors[2].cgColor] as CFArray,locations: [0,1]) { context.saveGState(); context.addRect(fill); context.clip(); context.drawLinearGradient(gradient,start: CGPoint(x: rtl ? bounds.width-5 : 5,y: y),end: CGPoint(x: rtl ? 5 : bounds.width-5,y: y),options: []); context.restoreGState() }
        if showsStops { for stop in [CGFloat(0),0.25,0.5,0.75,1] { let spot = CGRect(x: 5+width*(rtl ? 1-stop : stop)-4,y: y-4,width: 8,height: 8); let filled = presentedFraction >= stop; (filled ? colors[2] : colors[3]).setFill(); UIBezierPath(ovalIn: spot).fill(); (filled ? colors[2] : colors[0]).setStroke(); let edge = UIBezierPath(ovalIn: spot); edge.lineWidth = 0.8; edge.stroke() } }
        let thumb = CGRect(x: x-7*thumbScale,y: y-7*thumbScale,width: 14*thumbScale,height: 14*thumbScale)
        if theme.resolve(for: traitCollection).appearance == .dark && isEnabled && isActive && (isHovered || isUserTracking) { colors[4].setFill(); UIBezierPath(ovalIn: thumb.insetBy(dx: -3,dy: -3)).fill() }
        colors[3].setFill(); UIBezierPath(ovalIn: thumb).fill(); colors[2].setStroke(); let outline = UIBezierPath(ovalIn: thumb); outline.lineWidth = 2; outline.stroke()
        if isFocused && isEnabled { theme.resolve(for: traitCollection).componentColor(.sliderFocus).setStroke(); let focus = UIBezierPath(ovalIn: CGRect(x: x-10*thumbScale,y: y-10*thumbScale,width: 20*thumbScale,height: 20*thumbScale)); focus.lineWidth = 2; focus.stroke() }
    }
}
#endif
