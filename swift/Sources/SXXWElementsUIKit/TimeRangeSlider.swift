#if canImport(UIKit)
import UIKit

@MainActor
private final class TimeHandle: UIAccessibilityElement {
    var adjust: ((Int) -> Void)?
    override func accessibilityIncrement() { adjust?(1) }
    override func accessibilityDecrement() { adjust?(-1) }
}

/// A controlled timeline. All positions are elapsed seconds from the host's
/// origin. The host owns calendar, time zone and endpoint inclusion semantics.
@MainActor
public final class SXXWTimeRangeSlider: SXXWElementControl {
    public private(set) var selection = 0...0
    public var onValueChanged: ((ClosedRange<Int>) -> Void)?
    public var onEnd: ((ClosedRange<Int>) -> Void)?
    public var onCancel: ((ClosedRange<Int>) -> Void)?
    public var startLabel: String { didSet { startHandle.accessibilityLabel = startLabel } }
    public var endLabel: String { didSet { endHandle.accessibilityLabel = endLabel } }
    public var valueFormatter: ((Int) -> String)? { didSet { updateHandles() } }
    /// When supplied, a tap reports a zero-based bucket without editing the range.
    public var onBarTap: ((Int) -> Void)?
    /// Width of a partial final bucket compared with one full interval.
    public var lastBinFraction: CGFloat = 1 {
        didSet { if lastBinFraction != oldValue { setNeedsDisplay() } }
    }
    /// Uniform time buckets, optionally ending in a partial interval.
    /// Empty disables the histogram.
    public var distribution: [Int] = [] {
        didSet {
            guard distribution != oldValue else { return }
            let peak = CGFloat(max(1, distribution.max() ?? 1))
            heights = distribution.map { CGFloat(max(0, $0)) / peak }
            setNeedsDisplay()
        }
    }
    /// Equally spaced time labels, including the two ends.
    public var labels: [String] = [] {
        didSet { if labels != oldValue { invalidateIntrinsicContentSize(); setNeedsLayout(); setNeedsDisplay() } }
    }
    public override var isEnabled: Bool {
        didSet { if !isEnabled { drag = nil }; updateHandles() }
    }

    private enum Part { case start, interval, end }
    private struct Drag {
        let part: Part
        let originX: CGFloat
        let origin: ClosedRange<Int>
        var preview: ClosedRange<Int>
        var tapOrigin: CGPoint?
    }
    private var drag: Drag?
    private var duration = 0, step = 1, minimumSpan = 0
    private var heights: [CGFloat] = []
    private var labelFont = UIFont.systemFont(ofSize: 12)
    private lazy var startHandle = TimeHandle(accessibilityContainer: self)
    private lazy var endHandle = TimeHandle(accessibilityContainer: self)
    internal var presentedSelection: ClosedRange<Int> { drag?.preview ?? selection }

    public init(startLabel: String, endLabel: String, theme: SXXWUIKitTheme? = nil) {
        self.startLabel = startLabel
        self.endLabel = endLabel
        super.init(theme: theme)
        isOpaque = false
        contentMode = .redraw
        isAccessibilityElement = false
        semanticContentAttribute = .playback
        startHandle.accessibilityLabel = startLabel
        endHandle.accessibilityLabel = endLabel
        startHandle.adjust = { [weak self] in self?.adjust(.start, by: $0) }
        endHandle.adjust = { [weak self] in self?.adjust(.end, by: $0) }
        accessibilityElements = [startHandle, endHandle]
        NotificationCenter.default.addObserver(self, selector: #selector(stopTrackingSilently),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
        refreshTheme()
        updateHandles()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }

    /// Configuration and host updates never emit user events. A change to the
    /// scale cancels an in-flight gesture without committing its preview.
    public func configure(duration: Int, selection: ClosedRange<Int>, step: Int, minimumSpan: Int = 0) {
        let duration = min(Int.max / 4, max(0, duration))
        let step = max(1, min(step, duration)), span = min(duration, max(0, minimumSpan))
        if self.duration != duration || self.step != step || self.minimumSpan != span {
            drag = nil
            self.duration = duration
            self.step = step
            self.minimumSpan = span
        }
        setSelection(selection)
    }

    public func setSelection(_ value: ClosedRange<Int>) {
        let lower = min(max(0, value.lowerBound), duration - minimumSpan)
        selection = lower...max(lower + minimumSpan, min(duration, value.upperBound))
        if drag == nil { updateHandles() }
    }

    private var track: CGRect {
        let bottom = labels.isEmpty ? 10 : ceil(labelFont.lineHeight) + 13
        return CGRect(x: 10, y: 8, width: max(1, bounds.width - 20), height: max(1, bounds.height - 8 - bottom))
    }
    private func x(_ value: Int) -> CGFloat {
        track.minX + track.width * CGFloat(value) / CGFloat(max(1, duration))
    }
    private func thumbCenters() -> (start: CGPoint, end: CGPoint) {
        let left = x(presentedSelection.lowerBound), right = x(presentedSelection.upperBound)
        let offset = right - left < 44 ? track.height / 4 : 0
        return (CGPoint(x: left, y: track.midY - offset), CGPoint(x: right, y: track.midY + offset))
    }
    private var binWidth: CGFloat {
        let last = lastBinFraction > 0 && lastBinFraction < 1 ? lastBinFraction : 1
        return heights.count <= 1 ? track.width : track.width / (CGFloat(heights.count - 1) + last)
    }

    // Anchor movement to the original pointer and selection. This keeps an
    // off-centre grab still and prevents accumulated rounding error when panning.
    internal func beginUserInteraction(at point: CGPoint) -> Bool {
        guard isEnabled, duration > 0, drag == nil else { return false }
        let (start, end) = thumbCenters()
        let part: Part
        var originX = point.x
        let inside = point.x > start.x && point.x < end.x
        let hitWidth = inside ? min(22, (end.x - start.x) * 0.33) : 22
        if start.y != end.y, point.x >= start.x - 22, point.x <= end.x + 22 {
            if abs(point.y - track.midY) < 7 { part = .interval }
            else { part = point.y < track.midY ? .start : .end }
        } else if abs(point.x - start.x) <= hitWidth {
            part = .start
        } else if abs(point.x - end.x) <= hitWidth {
            part = .end
        } else if point.x < start.x {
            part = .start
            originX = start.x
        } else if point.x > end.x {
            part = .end
            originX = end.x
        } else {
            part = .interval
        }
        let canInspect = onBarTap != nil && !heights.isEmpty
        drag = Drag(part: part, originX: originX, origin: selection, preview: selection,
                    tapOrigin: canInspect ? point : nil)
        return drag != nil
    }

    private func moved(_ range: ClosedRange<Int>, part: Part, by raw: CGFloat) -> ClosedRange<Int> {
        let lower = range.lowerBound, upper = range.upperBound
        let span = upper - lower - minimumSpan
        let left = part == .end ? span : lower
        let right = part == .start ? span : duration - upper
        // A final partial step must still reach the exact boundary.
        let snapped = Int((raw / CGFloat(step)).rounded()) * step
        let delta: Int
        if raw <= -CGFloat(left) { delta = -left }
        else if raw >= CGFloat(right) { delta = right }
        else { delta = min(right, max(-left, snapped)) }
        switch part {
        case .start: return (lower + delta)...upper
        case .end: return lower...(upper + delta)
        case .interval: return (lower + delta)...(upper + delta)
        }
    }

    internal func continueUserInteraction(at point: CGPoint) {
        guard let drag else { return }
        if let tap = drag.tapOrigin {
            guard abs(tap.x - point.x) >= 4 else { return }
            self.drag?.tapOrigin = nil
        }
        let dx = point.x - drag.originX
        let ratio = min(1, max(-1, dx / track.width))
        let value = moved(drag.origin, part: drag.part, by: ratio * CGFloat(duration))
        guard value != drag.preview else { return }
        self.drag?.preview = value
        updateHandles()
        onValueChanged?(value)
    }

    internal func endUserInteraction(at point: CGPoint?, cancelled: Bool = false) {
        if let point, !cancelled { continueUserInteraction(at: point) }
        guard let current = drag else { return }
        drag = nil
        updateHandles()
        if cancelled { onCancel?(current.preview) }
        else if let tap = current.tapOrigin, !heights.isEmpty {
            let index = Int((tap.x - track.minX) / binWidth)
            onBarTap?(min(heights.count - 1, max(0, index)))
        } else { onEnd?(current.preview) }
    }

    private func adjust(_ part: Part, by direction: Int) {
        guard isEnabled, drag == nil else { return }
        let next = moved(selection, part: part, by: CGFloat(direction * step))
        guard selection != next else { return }
        onValueChanged?(next)
        if isEnabled { onEnd?(next) }
    }

    public override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        beginUserInteraction(at: touch.location(in: self))
    }
    public override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        continueUserInteraction(at: touch.location(in: self))
        return drag != nil
    }
    public override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
        endUserInteraction(at: touch?.location(in: self))
    }
    public override func cancelTracking(with event: UIEvent?) {
        endUserInteraction(at: nil, cancelled: true)
    }
    @objc private func stopTrackingSilently() {
        drag = nil
        updateHandles()
    }
    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopTrackingSilently() }
    }

    private func updateHandles() {
        let (start, end) = thumbCenters()
        func update(_ handle: TimeHandle, at center: CGPoint, value: Int) {
            handle.accessibilityValue = valueFormatter?(value) ?? String(value)
            handle.accessibilityTraits = isEnabled && duration > 0 ? .adjustable : [.adjustable, .notEnabled]
            handle.accessibilityFrameInContainerSpace = CGRect(
                x: min(max(0, center.x - 22), max(0, bounds.width - 44)), y: center.y - 22, width: 44, height: 44
            )
        }
        update(startHandle, at: start, value: presentedSelection.lowerBound)
        update(endHandle, at: end, value: presentedSelection.upperBound)
        setNeedsDisplay()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        updateHandles()
    }
    public override var intrinsicContentSize: CGSize {
        CGSize(width: 260, height: max(108, 94 + ceil(labelFont.lineHeight)))
    }
    public override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize, withHorizontalFittingPriority horizontal: UILayoutPriority,
                                                 verticalFittingPriority vertical: UILayoutPriority) -> CGSize {
        sxxwP1LeafFittingSize(intrinsicContentSize, target: targetSize, horizontal: horizontal, vertical: vertical)
    }
    public override func applyTheme(_ theme: SXXWResolvedTheme) {
        labelFont = sxxwP1Font(theme, .bodySmall, size: 12)
        alpha = isEnabled ? 1 : 0.5
        invalidateIntrinsicContentSize()
        setNeedsLayout()
        setNeedsDisplay()
    }

    public override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let t = theme.resolve(for: traitCollection)
        let accent = t.color(.brandDefault), muted = t.componentColor(.sliderLabel)
        let area = track
        let (start, end) = thumbCenters()
        let band = CGRect(x: start.x, y: area.minY, width: end.x - start.x, height: area.height)
        accent.withAlphaComponent(0.12).setFill()
        context.fill(band)
        let bars = UIBezierPath()
        if !heights.isEmpty {
            let width = binWidth
            for (index, height) in heights.enumerated() where height > 0 {
                let h = max(2, (area.height - 3) * height)
                let left = area.minX + CGFloat(index) * width
                let w = min(width, area.maxX - left)
                let gap = min(1.75, w * 0.2, max(0.7, width * 0.11))
                let bar = CGRect(x: left, y: area.maxY - h, width: w, height: h).insetBy(dx: gap, dy: 0)
                let r = min(3, bar.width / 2, bar.height / 2)
                bars.append(UIBezierPath(roundedRect: bar, byRoundingCorners: [.topLeft, .topRight],
                                         cornerRadii: CGSize(width: r, height: r)))
            }
        }
        muted.withAlphaComponent(0.46).setFill()
        bars.fill()
        context.fill(CGRect(x: area.minX, y: area.maxY - 1, width: area.width, height: 1))
        context.saveGState()
        context.clip(to: band)
        accent.setFill()
        bars.fill()
        context.fill(CGRect(x: area.minX, y: area.maxY - 3, width: area.width, height: 3))
        context.restoreGState()
        for point in [start, end] {
            accent.setFill()
            context.fill(CGRect(x: point.x - 1, y: area.minY, width: 2, height: area.height))
        }
        let height: CGFloat = start.y == end.y ? 39 : min(30, area.height / 2)
        for point in [start, end] {
            let thumb = CGRect(x: point.x - 7.5, y: point.y - height / 2, width: 15, height: height)
            context.saveGState()
            context.setShadow(offset: CGSize(width: 0, height: 1), blur: 4)
            t.color(.contentStrongFixed).setFill()
            UIBezierPath(roundedRect: thumb, cornerRadius: 8).fill()
            context.restoreGState()
            accent.setFill()
            UIBezierPath(roundedRect: thumb.insetBy(dx: 6.25, dy: height * 0.31), cornerRadius: 1).fill()
        }
        drawLabels(color: muted, in: area)
    }

    private func drawLabels(color: UIColor, in area: CGRect) {
        let attributes: [NSAttributedString.Key: Any] = [.font: labelFont, .foregroundColor: color]
        let spacing = area.width / CGFloat(max(1, labels.count - 1))
        var lastX = -CGFloat.infinity
        let widths = labels.map { ($0 as NSString).size(withAttributes: attributes).width }
        let endLimit = bounds.maxX - (widths.last ?? 0)
        for (index, label) in labels.enumerated() {
            let position = area.minX + CGFloat(index) * spacing
            let x = max(0, min(bounds.maxX - widths[index], position - widths[index] / 2))
            if index != 0 && (x < lastX + 4 || (index < labels.count - 1 && x + widths[index] + 4 > endLimit)) { continue }
            (label as NSString).draw(at: CGPoint(x: x, y: area.maxY + 10), withAttributes: attributes)
            lastX = x + widths[index]
        }
    }
}
#endif
