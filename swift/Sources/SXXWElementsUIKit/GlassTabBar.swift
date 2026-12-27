#if canImport(UIKit)
import UIKit

/// The host supplies localized labels and monochrome template icons.
public struct SXXWLiquidGlassTab: Equatable {
    public let icon: UIImage
    /// An alternate template image for the committed selection.
    public let selectedIcon: UIImage?
    public let label: String
    public let accessibleName: String?
    public init(icon: UIImage, label: String, accessibleName: String? = nil) {
        self.init(icon: icon, label: label, accessibleName: accessibleName, selectedIcon: nil)
    }
    public init(icon: UIImage, label: String, accessibleName: String? = nil, selectedIcon: UIImage?) {
        self.icon = icon
        self.selectedIcon = selectedIcon
        self.label = label
        self.accessibleName = accessibleName
    }
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.label == rhs.label && lhs.accessibleName == rhs.accessibleName &&
            lhs.icon.isEqual(rhs.icon) && lhs.selectedIcon == rhs.selectedIcon
    }
}

public enum SXXWGlassTabBarError: Error, Equatable {
    case emptyTabs, invalidSelectedIndex(Int), emptyAccessibleName(Int)
}
public enum SXXWGlassMaterialMode { case automatic, compatible, opaque }
public enum SXXWGlassMaterialKind { case nativeGlass, compatibleBlur, opaque }

/// Geometry and interaction recipes independently follow liquid_glass_widgets
/// 1.17.2 (Sebastian Degenaar, MIT). UIKit owns the renderer; optical properties
/// of its system material are not the Flutter shader's configurable parameters.
@MainActor
public final class SXXWLiquidGlassTabBar: SXXWElementView {
    public static let barHeight: CGFloat = 64
    public static let horizontalPadding: CGFloat = 20
    /// The top inset of the bar. The bottom inset is `bottomPadding`.
    public static let verticalPadding: CGFloat = 20
    public static let bottomPadding: CGFloat = 4
    public static let extent: CGFloat = barHeight + verticalPadding + bottomPadding
    public static let iconSize: CGFloat = 24
    public static let labelFontSize: CGFloat = 11
    public private(set) var tabs: [SXXWLiquidGlassTab]
    public var selectedIndex: Int {
        didSet {
            precondition(tabs.indices.contains(selectedIndex), "selectedIndex must address a tab")
            guard selectedIndex != oldValue, !updatingTabs else { return }
            pendingPresentation = nil
            updateAccessibility()
            retargetToCommittedSelection()
        }
    }
    /// Reports every activation, including reselection. The host commits the value.
    public var onSelected: ((Int) -> Void)?
    public var pendingPresentationIndex: Int? { pendingPresentation?.index }
    public var isEnabled = true { didSet { if !isEnabled { cancelInteraction() }; updateAccessibility() } }
    /// Hosts hiding a retained ancestor can stop this element explicitly.
    public var isActive = true { didSet { if !isActive { cancelInteraction() }; updateAccessibility() } }
    public var materialMode: SXXWGlassMaterialMode { didSet { if materialMode != oldValue { refreshTheme() } } }
    public var reduceTransparency = false { didSet { if reduceTransparency != oldValue { refreshTheme() } } }
    public private(set) var resolvedMaterial: SXXWGlassMaterialKind = .compatibleBlur

    private let backplate = UIVisualEffectView()
    private let indicator = UIVisualEffectView()
    private let unselectedContent = UIView()
    private let unselectedMask = CAShapeLayer()
    private let selectedContent = UIView()
    private let selectedMask = CAShapeLayer()
    private let glow = CAGradientLayer()
    private let track = SXXWGlassTrackingControl()
    private struct RenderState: Equatable {
        let frame: CGRect
        let isRightToLeft: Bool
        let alignment: CGFloat
        let velocity: CGFloat
        let intensity: CGFloat
        let sway: CGFloat
        let iconFractions: [CGFloat]
    }
    private final class PendingPresentation {
        let index: Int
        let origin: RenderState?
        let onFirstFrame: (Int) -> Void
        var cueRendered = false
        var deliveryDeferred = false

        init(index: Int, origin: RenderState?, onFirstFrame: @escaping (Int) -> Void) {
            self.index = index
            self.origin = origin
            self.onFirstFrame = onFirstFrame
        }
    }
    private var pendingPresentation: PendingPresentation?
    private var renderedState: RenderState?
    private var needsItemLayout = true
    private var items: [SXXWGlassTabButton] = []
    private var selectedItems: [SXXWGlassTabContent] = []
    private var tokens: [NSObjectProtocol] = []
    private var ready = false
    private var updatingTabs = false
    private var inactive = false
    private var down = false
    private var dragging = false
    private var startPoint = CGPoint.zero
    private var previousPoint = CGPoint.zero
    private var previousTime: CFTimeInterval = 0
    private var pointerVelocity: CGFloat = 0
    private var dragTarget: CGFloat = 0
    private var lastDirection: UIUserInterfaceLayoutDirection?
    private var alignmentTarget: CGFloat = 0
    private var alignmentIsInteractive = false
    private var iconSelectionTarget: Int?
    private var intensityTarget: CGFloat = 0
    private var swayTarget: CGFloat = 0
    internal private(set) var indicatorAlignment: CGFloat = 0
    internal private(set) var alignmentVelocity: CGFloat = 0
    internal private(set) var pressIntensity: CGFloat = 0
    private var intensityVelocity: CGFloat = 0
    private var sway: CGFloat = 0
    private var swayVelocity: CGFloat = 0
    internal private(set) var barFrame = CGRect.zero
    internal private(set) var indicatorFrame = CGRect.zero
    internal private(set) var contentScales: [CGFloat] = []
    internal private(set) var selectedIconFractions: [CGFloat] = []
    internal private(set) var animationRenderCount = 0
    internal var isInteracting: Bool { down || dragging }

    public init(tabs: [SXXWLiquidGlassTab], selectedIndex: Int, materialMode: SXXWGlassMaterialMode = .automatic, theme: SXXWUIKitTheme? = nil) throws {
        try Self.validate(tabs, selectedIndex: selectedIndex)
        self.tabs = tabs; self.selectedIndex = selectedIndex; self.materialMode = materialMode
        super.init(theme: theme)
        isAccessibilityElement = false
        backplate.isUserInteractionEnabled = false; indicator.isUserInteractionEnabled = false
        unselectedContent.isUserInteractionEnabled = false; unselectedContent.accessibilityElementsHidden = true
        selectedContent.isUserInteractionEnabled = false; selectedContent.accessibilityElementsHidden = true
        backplate.layer.cornerCurve = .continuous; indicator.layer.cornerCurve = .continuous
        backplate.clipsToBounds = true; indicator.clipsToBounds = true
        selectedMask.fillColor = UIColor.black.cgColor; selectedContent.layer.mask = selectedMask
        unselectedMask.fillColor = UIColor.black.cgColor; unselectedMask.fillRule = .evenOdd
        unselectedContent.layer.mask = unselectedMask
        addSubview(backplate)
        addSubview(unselectedContent); addSubview(track); addSubview(indicator); layer.addSublayer(glow); addSubview(selectedContent)
        // The transparent tracking surface owns pointer gestures. Its children
        // remain native controls for focus, keyboard and accessibility activation.
        track.owner = self; track.isAccessibilityElement = false; track.clipsToBounds = true
        glow.type = .radial; glow.startPoint = CGPoint(x: 0.5,y: 0.5); glow.endPoint = CGPoint(x: 1,y: 1)
        glow.isHidden = true
        rebuildItems()
        indicatorAlignment = physicalAlignment(for: selectedIndex); alignmentTarget = indicatorAlignment
        elementMotion.onAvailabilityChanged = { [weak self] in self?.motionAvailabilityChanged() }
        elementMotion.onFrameSampled = { [weak self] time in
            guard let self else { return }
            self.reconcileIntensity(at: time)
            self.render()
            self.publishChangedPresentation()
        }
        let center = NotificationCenter.default
        tokens.append(center.addObserver(forName: UIApplication.willResignActiveNotification,object: nil,queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.inactive = true; self?.cancelInteraction() } })
        tokens.append(center.addObserver(forName: UIApplication.didEnterBackgroundNotification,object: nil,queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.inactive = true; self?.cancelInteraction() } })
        tokens.append(center.addObserver(forName: UIApplication.didBecomeActiveNotification,object: nil,queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.inactive = false } })
        tokens.append(center.addObserver(forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,object: nil,queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.refreshTheme() } })
        if #available(iOS 26, *) {
            registerForTraitChanges([UITraitAccessibilityContrast.self]) { (view: SXXWLiquidGlassTabBar, _) in
                view.refreshTheme()
            }
        }
        ready = true; refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init(tabs:selectedIndex:theme:)") }
    deinit { tokens.forEach { NotificationCenter.default.removeObserver($0) } }

    private static func validate(_ tabs: [SXXWLiquidGlassTab], selectedIndex: Int) throws {
        guard !tabs.isEmpty else { throw SXXWGlassTabBarError.emptyTabs }
        guard tabs.indices.contains(selectedIndex) else { throw SXXWGlassTabBarError.invalidSelectedIndex(selectedIndex) }
        for (index, tab) in tabs.enumerated() where (tab.accessibleName ?? tab.label).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw SXXWGlassTabBarError.emptyAccessibleName(index)
        }
    }
    /// Atomically updates the immutable list and its authoritative selection.
    public func setTabs(_ tabs: [SXXWLiquidGlassTab], selectedIndex: Int) throws {
        try Self.validate(tabs, selectedIndex: selectedIndex)
        if self.tabs == tabs { self.selectedIndex = selectedIndex; return }
        pendingPresentation = nil
        down = false; dragging = false
        updatingTabs = true; self.tabs = tabs
        // Set list and selection together before any accessibility/layout work.
        self.selectedIndex = selectedIndex
        rebuildItems(); updatingTabs = false
        settleImmediately(); refreshTheme(); setNeedsLayout()
    }

    private func rebuildItems() {
        while items.count > tabs.count {
            let item = items.removeLast(); item.removeFromSuperview(); item.content.removeFromSuperview()
            selectedItems.removeLast().removeFromSuperview()
        }
        while items.count < tabs.count {
            let item = SXXWGlassTabButton(theme: theme), selected = SXXWGlassTabContent()
            item.owner = self; items.append(item); selectedItems.append(selected)
            track.addSubview(item); unselectedContent.addSubview(item.content); selectedContent.addSubview(selected)
        }
        for (index, tab) in tabs.enumerated() {
            items[index].index = index; items[index].content.configure(tab)
            selectedItems[index].configure(tab)
        }
        selectedIconFractions = iconFractions(for: selectedIndex)
        iconSelectionTarget = selectedIndex
        renderedState = nil
        needsItemLayout = true
        updateAccessibility(); invalidateIntrinsicContentSize()
    }
    private func updateAccessibility() {
        guard ready || !items.isEmpty else { return }
        let enabled = isEnabled && isActive
        if track.isEnabled != enabled { track.isEnabled = enabled }
        for (index,item) in items.enumerated() {
            if item.isEnabled != enabled { item.isEnabled = enabled }
            item.accessibilityLabel = tabs[index].accessibleName ?? tabs[index].label
            item.accessibilityTraits = index == selectedIndex ? [.button,.selected] : .button
            if !item.isEnabled { item.accessibilityTraits.insert(.notEnabled) }
        }
    }
    internal func activateTab(at index: Int) {
        guard isEnabled, isActive, tabs.indices.contains(index) else { return }
        onSelected?(index)
    }

    /// Starts the visual transition before the host commits its selection.
    /// Once a visible cue has been drawn, let it stand for a display interval
    /// before calling `onFirstFrame`. Commit `selectedIndex` in the callback to
    /// keep the transition. New requests replace the pending callback. If a
    /// frame isn't needed, the callback runs synchronously.
    public func presentSelection(_ index: Int, onFirstFrame: @escaping (Int) -> Void) {
        guard tabs.indices.contains(index), isEnabled, isActive, !inactive, !isHidden else { return }
        let previous = pendingPresentation
        let origin = renderedState
        let request = PendingPresentation(index: index, origin: origin, onFirstFrame: onFirstFrame)
        pendingPresentation = request
        guard canAnimate, hasVisibleTrack, let origin, !isAtTarget(index, state: origin) else {
            snapSelection(to: index)
            render()
            publish(request)
            return
        }

        let time = sampleMotion()
        if previous?.index != index {
            // A newer request begins at the last applied pose, including its
            // velocity and icon blend. Silent samples were never visible.
            elementMotion.cancel("glass.position")
            elementMotion.cancel("glass.icons")
            indicatorAlignment = origin.alignment
            alignmentVelocity = origin.velocity
            selectedIconFractions = origin.iconFractions
        }
        moveIndicator(to: physicalAlignment(for: index), interactive: false, at: time)
        transitionIcons(to: index, at: time)
        reconcileIntensity(at: time)
    }

    /// Discards the pending callback and returns to the host's selection.
    public func cancelPendingPresentation() {
        guard pendingPresentation != nil else { return }
        pendingPresentation = nil
        retargetToCommittedSelection()
    }

    private var visualSelectionIndex: Int { pendingPresentationIndex ?? selectedIndex }
    private var hasVisibleTrack: Bool { track.bounds.width > 8 && track.bounds.height > 0 }

    private func retargetToCommittedSelection() {
        let time = sampleMotion()
        let target = physicalAlignment(for: selectedIndex)
        let interactive = alignmentTarget == target && elementMotion.contains("glass.position") ? alignmentIsInteractive : dragging
        moveIndicator(to: target, interactive: interactive, at: time)
        transitionIcons(to: selectedIndex, at: time)
        reconcileIntensity(at: time)
        if !canAnimate { render() }
    }

    private func isAtTarget(_ index: Int, state: RenderState) -> Bool {
        state.alignment == physicalAlignment(for: index) && state.iconFractions == iconFractions(for: index)
    }

    private func publishChangedPresentation() {
        guard let request = pendingPresentation, !request.deliveryDeferred,
              let origin = request.origin, let state = renderedState else { return }
        if request.cueRendered || !hasVisibleTrack {
            deferPublication(request)
            return
        }

        let alignment = physicalAlignment(for: request.index)
        // Measure travel of the indicator center. Pressure, sway and velocity
        // can change the bounds without moving selection toward its target.
        let rowWidth = trackRow.width
        let pointsPerAlignmentUnit = (rowWidth - rowWidth / CGFloat(tabs.count)) / 2
        let positionProgress = (abs(origin.alignment - alignment) - abs(state.alignment - alignment)) * pointsPerAlignmentUnit
        let targetFractions = iconFractions(for: request.index)
        let iconMovedTowardTarget = targetFractions.indices.contains { index in
            let target = Float(targetFractions[index])
            let progress = abs(Float(origin.iconFractions[index]) - target) - abs(Float(state.iconFractions[index]) - target)
            return progress >= 0.03
        }
        guard positionProgress >= 1 || iconMovedTowardTarget || isAtTarget(request.index, state: state) else { return }
        request.cueRendered = true
        // A completed short transition may have no further display sample.
        if !hasActiveMotion { deferPublication(request) }
    }

    private var hasActiveMotion: Bool {
        elementMotion.contains("glass.position") || elementMotion.contains("glass.icons") ||
            elementMotion.contains("glass.intensity") || elementMotion.contains("glass.sway")
    }

    private func deferPublication(_ request: PendingPresentation) {
        guard !request.deliveryDeferred else { return }
        request.deliveryDeferred = true
        // Run the host update after the animation render returns. Only the
        // current request may publish on the next main-queue turn.
        DispatchQueue.main.async { [weak self, weak request] in
            if let request { self?.publish(request) }
        }
    }

    private func publish(_ request: PendingPresentation) {
        guard pendingPresentation === request else { return }
        pendingPresentation = nil
        request.onFirstFrame(request.index)
        // A synchronous host may have refused, replaced or superseded the
        // proposal during delivery. Only an unhandled refusal needs rollback.
        if pendingPresentation == nil && selectedIndex != request.index {
            retargetToCommittedSelection()
        }
    }

    private var scaledBarHeight: CGFloat {
        let font = resolvedLabelFont(selected: false)
        return max(Self.barHeight, Self.iconSize + 4 + ceil(font.lineHeight) + 8)
    }
    public override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: scaledBarHeight + Self.verticalPadding + Self.bottomPadding)
    }
    public override func sizeThatFits(_ size: CGSize) -> CGSize { CGSize(width: size.width,height: intrinsicContentSize.height) }
    public override func layoutSubviews() {
        super.layoutSubviews()
        guard ready else { return }
        let height = min(scaledBarHeight, max(0, bounds.height - Self.verticalPadding - Self.bottomPadding))
        let originY = max(0, (bounds.height - height + Self.verticalPadding - Self.bottomPadding) / 2)
        let width = max(0, bounds.width - Self.horizontalPadding * 2)
        let frame = CGRect(x: Self.horizontalPadding, y: originY, width: width, height: height)
        let direction = effectiveUserInterfaceLayoutDirection
        guard needsItemLayout || frame != barFrame || direction != lastDirection else { return }
        needsItemLayout = false
        barFrame = frame
        track.frame = barFrame; unselectedContent.frame = barFrame; selectedContent.frame = barFrame
        for index in items.indices {
            let frame = cellFrame(for: index)
            items[index].frame = frame
            items[index].content.frame = frame
            // A view's frame is undefined while transformed. Bounds/center
            // preserve the active magnification through a host layout pass.
            selectedItems[index].bounds = CGRect(origin: .zero,size: frame.size)
            selectedItems[index].center = CGPoint(x: frame.midX,y: frame.midY)
        }
        if lastDirection != direction {
            lastDirection = direction
            let time = sampleMotion()
            moveIndicator(to: physicalAlignment(for: visualSelectionIndex), interactive: false, at: time)
            reconcileIntensity(at: time)
        }
        render()
    }
    private func cellFrame(for index: Int) -> CGRect {
        let row = trackRow, count = CGFloat(tabs.count)
        let physical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count - 1 - index : index
        return CGRect(x: row.minX + CGFloat(physical)*row.width/count,y: row.minY,width: row.width/count,height: row.height)
    }
    private var trackRow: CGRect {
        CGRect(x: min(4,track.bounds.width/2),y: min(4,track.bounds.height/2),width: max(0,track.bounds.width-8),height: max(0,track.bounds.height-8))
    }
    private func physicalAlignment(for index: Int) -> CGFloat {
        guard tabs.count > 1 else { return 0 }
        let physical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-index : index
        return CGFloat(physical) / CGFloat(tabs.count-1)*2-1
    }
    private func logicalIndex(at point: CGPoint) -> Int {
        let width = max(1,track.bounds.width)
        let physical = min(tabs.count-1,max(0,Int(floor(point.x/width*CGFloat(tabs.count)))))
        return effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-physical : physical
    }
    private func alignment(at point: CGPoint) -> CGFloat {
        guard tabs.count > 1 else { return 0 }
        let row = trackRow, cellWidth = row.width/CGFloat(tabs.count)
        let normalized = (point.x-row.minX-cellWidth/2)/max(1,row.width-cellWidth)
        let resisted = normalized < 0 ? -min(0.3,-normalized*0.4) : normalized > 1 ? 1+min(0.3,(normalized-1)*0.4) : normalized
        return resisted*2-1
    }

    internal func beginInteraction(at point: CGPoint, timestamp: TimeInterval? = nil) {
        guard isEnabled, isActive, !inactive, point.x.isFinite, point.y.isFinite else { return }
        let time = sampleMotion()
        down = true; dragging = false
        startPoint = point; previousPoint = point; previousTime = timestamp ?? time; pointerVelocity = 0
        // A tap gives pressure feedback at the committed position. Only a
        // drag may preview another position before the host accepts selection.
        reconcileIntensity(at: time)
    }
    internal func moveInteraction(to point: CGPoint, timestamp: TimeInterval? = nil) {
        guard down, point.x.isFinite, point.y.isFinite else { return }
        let now = elementMotion.timeSource()
        let touchTime = timestamp ?? now
        let elapsed = touchTime - previousTime
        let delta = point.x - previousPoint.x
        let velocity = elapsed > 0 ? delta / CGFloat(elapsed) : 0
        pointerVelocity = velocity.isFinite ? velocity : 0
        previousPoint = point; previousTime = touchTime
        let supersedesPresentation = !dragging && pendingPresentation != nil
        if !dragging && abs(point.x-startPoint.x) >= 3 { dragging = true }
        guard dragging else { return }
        dragTarget = alignment(at: point)
        elementMotion.step(at: now, presentsFrame: false)
        if supersedesPresentation {
            pendingPresentation = nil
            transitionIcons(to: selectedIndex, at: now)
        }
        moveIndicator(to: dragTarget, interactive: true, at: now)
        setSway(abs(delta) > 4 ? min(0.75,max(-0.75,delta*0.08)) : 0, at: now)
        if !canAnimate { render() }
    }
    private func releaseVelocity(at point: CGPoint, timestamp: TimeInterval) -> CGFloat {
        let elapsed = timestamp - previousTime
        // A pause of more than 40 ms ends the fling.
        guard elapsed >= 0, elapsed <= 0.04 else { return 0 }
        let delta = point.x - previousPoint.x
        guard delta.isFinite else { return 0 }
        if delta == 0 { return pointerVelocity }
        if elapsed == 0 { return delta.sign == pointerVelocity.sign ? pointerVelocity : 0 }
        let velocity = delta / CGFloat(elapsed)
        return velocity.isFinite ? velocity : 0
    }

    internal func endInteraction(at point: CGPoint?, timestamp: TimeInterval? = nil) {
        guard down else { return }
        let wasDragging = dragging
        down = false; dragging = false
        if wasDragging {
            var releaseAlignment = dragTarget
            var velocity: CGFloat = 0
            if let point, point.x.isFinite, point.y.isFinite {
                releaseAlignment = alignment(at: point)
                velocity = releaseVelocity(at: point, timestamp: timestamp ?? elementMotion.timeSource()) / max(1, track.bounds.width)
            }
            let physical = Int(((releaseAlignment+1)/2*CGFloat(max(0,tabs.count-1))).rounded())
            var target = min(tabs.count-1,max(0,physical))
            if velocity > 0.5 { target = min(tabs.count-1,target+1) }
            else if velocity < -0.5 { target = max(0,target-1) }
            let logical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-target : target
            completeInteraction(at: logical)
        } else { completeInteraction(at: logicalIndex(at: startPoint)) }
    }
    /// A cancelled pointer drag follows the reference's nearest-tab resolution;
    /// lifecycle/host cancellation uses cancelInteraction() and never commits.
    internal func cancelTrackingInteraction() {
        guard down, dragging, isEnabled, isActive, !inactive, window != nil else { cancelInteraction(); return }
        down = false; dragging = false
        let physical = min(tabs.count-1,max(0,Int(((dragTarget+1)/2*CGFloat(max(0,tabs.count-1))).rounded())))
        let logical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-physical : physical
        completeInteraction(at: logical)
    }
    private func completeInteraction(at index: Int) {
        activateTab(at: index)
        // The callback may defer commitment until the first visual frame.
        // Honor the preview while that request is pending.
        let time = sampleMotion()
        moveIndicator(to: physicalAlignment(for: visualSelectionIndex), interactive: false, at: time)
        setSway(0, at: time)
        reconcileIntensity(at: time)
        if !canAnimate { render() }
    }
    /// Cancels transient feedback without creating a user selection.
    public func cancelInteraction() {
        pendingPresentation = nil
        down = false; dragging = false
        settleImmediately()
        render()
    }
    private func settleImmediately() {
        elementMotion.finishAll()
        snapSelection(to: selectedIndex)
        pressIntensity = 0; intensityTarget = 0; intensityVelocity = 0
        sway = 0; swayTarget = 0; swayVelocity = 0
    }
    private func snapSelection(to index: Int) {
        elementMotion.cancel("glass.position")
        elementMotion.cancel("glass.icons")
        indicatorAlignment = physicalAlignment(for: index)
        alignmentTarget = indicatorAlignment; alignmentIsInteractive = false; alignmentVelocity = 0
        selectedIconFractions = iconFractions(for: index)
        iconSelectionTarget = index
    }
    private func sampleMotion() -> CFTimeInterval {
        let time = elementMotion.timeSource()
        elementMotion.step(at: time, presentsFrame: false)
        return time
    }
    private func moveIndicator(to target: CGFloat, interactive: Bool, at time: CFTimeInterval) {
        guard ready else { return }
        if target == alignmentTarget && interactive == alignmentIsInteractive && elementMotion.contains("glass.position") { return }
        alignmentTarget = target; alignmentIsInteractive = interactive
        if !canAnimate || (indicatorAlignment == target && alignmentVelocity == 0) {
            elementMotion.cancel("glass.position")
            indicatorAlignment = target; alignmentVelocity = 0
            return
        }
        let spring = SXXWGlassSpring(from: indicatorAlignment,to: target,velocity: alignmentVelocity,response: interactive ? 0.15 : 0.35,bounce: interactive ? 0.14 : 0.15)
        elementMotion.animate("glass.position", duration: spring.lifetime, startingAt: time) { [weak self] fraction in
            guard let self else { return }
            let sample = spring.sample(fraction: fraction)
            self.indicatorAlignment = sample.value; self.alignmentVelocity = sample.velocity
        }
    }
    private var canAnimate: Bool { isActive && !inactive && elementMotion.canAnimate }
    private func reconcileIntensity(at time: CFTimeInterval) {
        let target: CGFloat = canAnimate && (down || dragging || abs(indicatorAlignment - physicalAlignment(for: visualSelectionIndex)) > 0.05) ? 1 : 0
        guard target != intensityTarget else { return }
        intensityTarget = target
        let spring = SXXWGlassSpring(from: pressIntensity,to: target,velocity: intensityVelocity,response: 0.3,bounce: 0.15)
        elementMotion.animate("glass.intensity", duration: canAnimate ? spring.lifetime : 0, startingAt: time) { [weak self] fraction in
            guard let self else { return }; let sample = spring.sample(fraction: fraction)
            self.pressIntensity = sample.value; self.intensityVelocity = sample.velocity
        }
    }
    private func setSway(_ offset: CGFloat, at time: CFTimeInterval) {
        let target = canAnimate ? offset : 0
        guard target != swayTarget else { return }
        swayTarget = target
        let spring = SXXWGlassSpring(from: sway,to: target,velocity: swayVelocity,response: 0.25,bounce: 0)
        elementMotion.animate("glass.sway", duration: canAnimate ? spring.lifetime : 0, startingAt: time) { [weak self] fraction in
            guard let self else { return }; let sample = spring.sample(fraction: fraction)
            self.sway = sample.value; self.swayVelocity = sample.velocity
        }
    }
    private func iconFractions(for selected: Int) -> [CGFloat] {
        tabs.indices.map { index in index == selected && tabs[index].selectedIcon != nil ? 1 : 0 }
    }
    private func transitionIcons(to index: Int, at time: CFTimeInterval) {
        if iconSelectionTarget == index && elementMotion.contains("glass.icons") { return }
        iconSelectionTarget = index
        let from = selectedIconFractions
        let targets = iconFractions(for: index)
        if !canAnimate || from == targets {
            elementMotion.cancel("glass.icons")
            selectedIconFractions = targets
            return
        }
        elementMotion.animate("glass.icons", duration: 0.22, startingAt: time) { [weak self] fraction in
            let progress = SXXWMotionCurve.easeInOut.value(fraction)
            self?.selectedIconFractions = zip(from, targets).map { SXXWMotionTiming.lerp($0, $1, progress) }
        }
    }
    private func motionAvailabilityChanged() {
        if window == nil || inactive || !isActive { cancelInteraction() }
        else if !elementMotion.canAnimate {
            // Keep a live pointer usable while ending all nonessential feedback.
            snapSelection(to: visualSelectionIndex)
            if dragging { indicatorAlignment = dragTarget; alignmentTarget = dragTarget }
            pressIntensity = 0; intensityTarget = 0; intensityVelocity = 0
            sway = 0; swayTarget = 0; swayVelocity = 0
            render()
            // SwiftUI can change this preference while updating the
            // representable. Don't publish its binding inside that update.
            if let request = pendingPresentation { deferPublication(request) }
        }
    }
    internal override func motionPreferenceDidChange() { motionAvailabilityChanged() }
    public override func didMoveToWindow() { super.didMoveToWindow(); if ready && window == nil { cancelInteraction() } }
    public override var isHidden: Bool { didSet { if ready && isHidden { cancelInteraction() } } }

    private func render() {
        guard ready, !items.isEmpty else { return }
        let isRightToLeft = lastDirection == .rightToLeft
        let velocity = canAnimate ? alignmentVelocity : 0
        let intensity = min(1, max(0, pressIntensity))
        let state = RenderState(frame: barFrame, isRightToLeft: isRightToLeft, alignment: indicatorAlignment,
                                velocity: velocity, intensity: intensity, sway: sway, iconFractions: selectedIconFractions)
        guard state != renderedState else { return }
        renderedState = state
        animationRenderCount &+= 1
        let empty = track.bounds.width <= 0 || track.bounds.height <= 0
        track.isHidden = empty; indicator.isHidden = empty; unselectedContent.isHidden = empty; selectedContent.isHidden = empty
        if empty {
            backplate.frame = barFrame; indicatorFrame = .zero
            glow.isHidden = true; contentScales = Array(repeating: 1,count: tabs.count); return
        }
        let row = trackRow
        let cellWidth = row.width/CGFloat(tabs.count)
        let x = tabs.count == 1 ? row.midX : row.minX+cellWidth/2+(indicatorAlignment+1)/2*(row.width-cellWidth)
        let rest = CGRect(x: x-cellWidth/2,y: row.minY,width: cellWidth,height: row.height)
        let expanded = rest.insetBy(dx: -12*intensity,dy: -8*intensity)
        let distortion = min(1, abs(velocity) / 10) * 0.8
        let scaleX = 1-distortion*0.5, scaleY = 1+distortion*0.3
        indicatorFrame = expanded.offsetBy(dx: barFrame.minX+sway,dy: barFrame.minY)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        backplate.frame = barFrame.offsetBy(dx: sway,dy: 0); backplate.layer.cornerRadius = min(32,barFrame.height/2)
        indicator.bounds = CGRect(origin: .zero,size: expanded.size)
        indicator.center = CGPoint(x: indicatorFrame.midX,y: indicatorFrame.midY)
        indicator.transform = CGAffineTransform(scaleX: scaleX,y: scaleY)
        indicator.layer.cornerRadius = min(28,expanded.height/2)
        selectedMask.frame = selectedContent.bounds
        unselectedMask.frame = unselectedContent.bounds
        var transform = CGAffineTransform(translationX: expanded.midX+sway,y: expanded.midY).scaledBy(x: scaleX,y: scaleY).translatedBy(x: -expanded.midX,y: -expanded.midY)
        let pill = UIBezierPath(roundedRect: expanded,cornerRadius: min(28,expanded.height/2)).cgPath.copy(using: &transform)!
        selectedMask.path = pill
        // Match the reference's complementary clips: unselected content is
        // visible outside this exact pill, selected magnified content inside.
        // Native hit/focus/AX controls stay in the separate, unmasked track.
        let inverse = UIBezierPath(rect: unselectedContent.bounds)
        inverse.append(UIBezierPath(cgPath: pill)); unselectedMask.path = inverse.cgPath
        glow.frame = CGRect(x: barFrame.minX+x+sway-42,y: barFrame.midY-42,width: 84,height: 84)
        glow.opacity = Float(intensity*0.2); glow.isHidden = intensity == 0
        let pillIndex = tabs.count == 1 ? 0 : (indicatorAlignment + 1) / 2 * CGFloat(tabs.count - 1)
        contentScales = items.indices.map { index in
            let physical = isRightToLeft ? tabs.count - 1 - index : index
            let distance = abs(pillIndex-CGFloat(physical))
            let t = 1-min(1,max(0,(distance-0.52)/0.36)), proximity = t*t*(3-2*t)
            return 1+0.15*intensity*proximity
        }
        for (index, content) in selectedItems.enumerated() {
            content.transform = CGAffineTransform(scaleX: contentScales[index], y: contentScales[index])
            let iconFraction = selectedIconFractions[index]
            content.setIconFraction(iconFraction)
            items[index].content.setIconFraction(iconFraction)
        }
        CATransaction.commit()
    }

    fileprivate func resolvedLabelFont(selected: Bool) -> UIFont {
        let resolved = theme.resolve(for: traitCollection), explicit = resolved.configuration.overrides(for: resolved.appearance).scalars
        let size = explicit["typography.labelSmall.size"] ?? explicit["font.size.s12"] ?? Double(Self.labelFontSize)
        let weight = explicit["typography.labelSmall.weight"] ?? explicit["font.weight.body"] ?? (selected ? 600 : 500)
        let local = try! SXXWThemeOverrides(scalars: ["typography.labelSmall.size": size,"typography.labelSmall.weight": weight])
        return try! theme.resolve(for: traitCollection,local: local).font(.labelSmall)
    }
    private func applyMaterials(background: UIColor, indicatorFill: UIColor, appearance: SXXWThemeAppearance) {
        let opaque = reduceTransparency || UIAccessibility.isReduceTransparencyEnabled || materialMode == .opaque
        if opaque {
            backplate.effect = nil
            backplate.contentView.backgroundColor = background
            indicator.effect = nil
            resolvedMaterial = .opaque
            return
        }

        let dark = appearance == .dark
        let surfaceTint = background.withAlphaComponent(dark ? 0.06 : 0.1)
        #if compiler(>=6.2)
        if #available(iOS 26, *), materialMode == .automatic {
            let highContrast = traitCollection.accessibilityContrast == .high
            let glass = UIGlassEffect(style: highContrast ? .regular : .clear)
            glass.isInteractive = true
            if highContrast {
                glass.tintColor = surfaceTint
                let pill = UIGlassEffect(style: .clear)
                pill.isInteractive = true
                pill.tintColor = indicatorFill
                indicator.effect = pill
            } else {
                glass.tintColor = (dark ? UIColor.black : UIColor.white).withAlphaComponent(0.28)
                indicator.effect = nil
            }
            backplate.effect = glass
            backplate.contentView.backgroundColor = highContrast ? surfaceTint : .clear
            resolvedMaterial = .nativeGlass
            return
        }
        #endif

        backplate.effect = UIBlurEffect(style: .systemThinMaterial)
        backplate.contentView.backgroundColor = surfaceTint
        indicator.effect = nil
        resolvedMaterial = .compatibleBlur
    }

    public override func applyTheme(_ resolved: SXXWResolvedTheme) {
        guard ready else { return }
        let primary = try! resolved.semanticColor("content.primary"), brand = try! resolved.semanticColor("brand.normal")
        // Flutter's ColorScheme.surface is the shared container.primary role.
        let background = try! resolved.semanticColor("container.primary")
        let indicatorFill = primary.withAlphaComponent(0.06)
        applyMaterials(background: background, indicatorFill: indicatorFill, appearance: resolved.appearance)
        indicator.contentView.backgroundColor = indicatorFill
        glow.colors = [primary.withAlphaComponent(0.04).cgColor,UIColor.clear.cgColor]
        let font = resolvedLabelFont(selected: true)
        for (index,item) in items.enumerated() {
            item.setTheme(theme)
            selectedItems[index].label.font = font; selectedItems[index].label.textColor = brand; selectedItems[index].setIconTint(brand)
            selectedItems[index].setNeedsLayout()
        }
        updateAccessibility(); invalidateIntrinsicContentSize(); setNeedsLayout()
    }
}

@MainActor
private final class SXXWGlassTabContent: UIView {
    private let icon = UIImageView()
    private let alternateIcon = UIImageView()
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame); isUserInteractionEnabled = false; accessibilityElementsHidden = true
        icon.contentMode = .scaleAspectFit; alternateIcon.contentMode = .scaleAspectFit
        alternateIcon.layer.opacity = 0
        label.textAlignment = .center; label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail; label.adjustsFontForContentSizeCategory = true
        addSubview(icon); addSubview(alternateIcon); addSubview(label)
    }
    convenience init() { self.init(frame: .zero) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    func configure(_ tab: SXXWLiquidGlassTab) {
        icon.image = tab.icon.withRenderingMode(.alwaysTemplate)
        alternateIcon.image = tab.selectedIcon?.withRenderingMode(.alwaysTemplate)
        label.text = tab.label
    }
    func setIconTint(_ color: UIColor) {
        icon.tintColor = color
        alternateIcon.tintColor = color
    }
    func setIconFraction(_ fraction: CGFloat) {
        let opacity = Float(fraction)
        guard alternateIcon.layer.opacity != opacity else { return }
        icon.layer.opacity = 1 - opacity
        alternateIcon.layer.opacity = opacity
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let textHeight = ceil(label.font?.lineHeight ?? 14), total = 24+4+textHeight
        let y = (bounds.height-total)/2
        icon.frame = CGRect(x: (bounds.width-24)/2,y: y,width: 24,height: 24)
        alternateIcon.frame = icon.frame
        label.frame = CGRect(x: 2,y: y+28,width: max(0,bounds.width-4),height: textHeight)
    }
}
@MainActor
private final class SXXWGlassTabButton: SXXWElementControl {
    weak var owner: SXXWLiquidGlassTabBar?
    var index = 0
    let content = SXXWGlassTabContent()
    override init(theme: SXXWUIKitTheme) {
        super.init(theme: theme); isAccessibilityElement = true
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    override func activate() { guard isInteractionAvailable else { return }; owner?.activateTab(at: index) }
    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        content.label.font = owner?.resolvedLabelFont(selected: false) ?? resolved.font(.labelSmall)
        let primary = try! resolved.semanticColor("content.primary")
        content.label.textColor = primary; content.setIconTint(primary)
        content.setNeedsLayout()
        layer.cornerRadius = 12; layer.borderWidth = isFocused ? 2 : 0; layer.borderColor = try! resolved.semanticColor("brand.normal").cgColor
        setNeedsLayout()
    }
}
@MainActor
private final class SXXWGlassTrackingControl: UIControl, UIGestureRecognizerDelegate {
    weak var owner: SXXWLiquidGlassTabBar?
    // Claims only horizontal movement in this bar. UIControl still owns the
    // pointer lifecycle; no permanent dependency is installed on a host nav.
    private let horizontalPan = UIPanGestureRecognizer(target: nil,action: nil)
    override init(frame: CGRect) {
        super.init(frame: frame)
        horizontalPan.delegate = self; horizontalPan.cancelsTouchesInView = false
        horizontalPan.delaysTouchesBegan = false; horizontalPan.delaysTouchesEnded = false
        addGestureRecognizer(horizontalPan)
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === horizontalPan, isEnabled, owner?.isActive == true else { return false }
        let velocity = horizontalPan.velocity(in: self)
        return abs(velocity.x) > abs(velocity.y)
    }
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === horizontalPan else { return false }
        var responder: UIResponder? = next
        while let current = responder {
            if let controller = current as? UIViewController,
               let navigation = (controller as? UINavigationController) ?? controller.navigationController {
                if otherGestureRecognizer === navigation.interactivePopGestureRecognizer { return true }
                #if compiler(>=6.2)
                if #available(iOS 26.0, *), otherGestureRecognizer === navigation.interactiveContentPopGestureRecognizer { return true }
                #endif
            }
            responder = current.next
        }
        return false
    }
    override func hitTest(_ point: CGPoint,with event: UIEvent?) -> UIView? {
        guard isEnabled, isUserInteractionEnabled, !isHidden, alpha > 0.01, self.point(inside: point,with: event) else { return nil }
        return self
    }
    override func beginTracking(_ touch: UITouch,with event: UIEvent?) -> Bool {
        owner?.beginInteraction(at: touch.location(in: self), timestamp: touch.timestamp)
        return true
    }
    override func continueTracking(_ touch: UITouch,with event: UIEvent?) -> Bool {
        owner?.moveInteraction(to: touch.location(in: self), timestamp: touch.timestamp)
        return true
    }
    override func endTracking(_ touch: UITouch?,with event: UIEvent?) {
        owner?.endInteraction(at: touch?.location(in: self), timestamp: touch?.timestamp)
    }
    override func cancelTracking(with event: UIEvent?) { owner?.cancelTrackingInteraction() }
}

/// Closed-form damped oscillator. Response/bounce match the published spring
/// parameters (150ms/.14 tracking; 350ms/.15 release; 300ms/.15 press).
internal struct SXXWGlassSpring {
    let from: CGFloat, to: CGFloat, velocity: CGFloat, response: TimeInterval, bounce: CGFloat
    var lifetime: TimeInterval { response*3 }
    func sample(fraction: CGFloat) -> (value: CGFloat,velocity: CGFloat) {
        if fraction >= 1 { return (to,0) }
        let time = CGFloat(lifetime)*max(0,fraction), omega = 2*CGFloat.pi/CGFloat(response), damping = 1-bounce
        let displacement = from-to
        if damping >= 0.999999 {
            let b = velocity+omega*displacement, decay = exp(-omega*time)
            return (to+(displacement+b*time)*decay,(b-omega*(displacement+b*time))*decay)
        }
        let frequency = omega*sqrt(1-damping*damping), decay = exp(-damping*omega*time)
        let b = (velocity+damping*omega*displacement)/frequency
        let oscillation = displacement*cos(frequency*time)+b*sin(frequency*time)
        let derivative = -displacement*frequency*sin(frequency*time)+b*frequency*cos(frequency*time)
        return (to+decay*oscillation,decay*(derivative-damping*omega*oscillation))
    }
}
#endif
