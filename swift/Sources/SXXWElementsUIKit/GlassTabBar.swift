#if canImport(UIKit)
import UIKit

/// The host supplies localized labels and monochrome template icons.
public struct SXXWLiquidGlassTab {
    public let icon: UIImage
    public let label: String
    public let accessibleName: String?
    public init(icon: UIImage, label: String, accessibleName: String? = nil) {
        self.icon = icon; self.label = label; self.accessibleName = accessibleName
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
    public static let bottomPadding: CGFloat = 10
    public static let extent: CGFloat = barHeight + verticalPadding + bottomPadding
    public static let iconSize: CGFloat = 24
    public static let labelFontSize: CGFloat = 11
    public private(set) var tabs: [SXXWLiquidGlassTab]
    public var selectedIndex: Int {
        didSet {
            precondition(tabs.indices.contains(selectedIndex), "selectedIndex must address a tab")
            guard selectedIndex != oldValue, !updatingTabs else { return }
            updateAccessibility(); moveIndicator(to: physicalAlignment(for: selectedIndex), interactive: dragging)
        }
    }
    /// Reports every activation, including reselection. The host commits the value.
    public var onSelected: ((Int) -> Void)?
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
    private var gestureGeneration: UInt64 = 0
    private var lastDirection: UIUserInterfaceLayoutDirection?
    private var alignmentTarget: CGFloat = 0
    private var alignmentIsInteractive = false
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
    internal var isInteracting: Bool { down || dragging }

    public init(tabs: [SXXWLiquidGlassTab], selectedIndex: Int, materialMode: SXXWGlassMaterialMode = .automatic, theme: SXXWUIKitTheme) throws {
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
        let unchanged = self.tabs.count == tabs.count && zip(self.tabs,tabs).allSatisfy { $0.label == $1.label && $0.accessibleName == $1.accessibleName && $0.icon.isEqual($1.icon) }
        if unchanged { self.selectedIndex = selectedIndex; return }
        cancelInteraction(); updatingTabs = true; self.tabs = tabs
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
        updateAccessibility(); invalidateIntrinsicContentSize()
    }
    private func updateAccessibility() {
        guard ready || !items.isEmpty else { return }
        track.isEnabled = isEnabled && isActive
        for (index,item) in items.enumerated() {
            item.isEnabled = isEnabled && isActive
            item.accessibilityLabel = tabs[index].accessibleName ?? tabs[index].label
            item.accessibilityTraits = index == selectedIndex ? [.button,.selected] : .button
            if !item.isEnabled { item.accessibilityTraits.insert(.notEnabled) }
        }
    }
    internal func activateTab(at index: Int) {
        guard isEnabled, isActive, tabs.indices.contains(index) else { return }
        onSelected?(index)
        scheduleReconciliation()
    }
    private func scheduleReconciliation() {
        let captured = gestureGeneration
        DispatchQueue.main.async { [weak self] in
            guard let self, self.gestureGeneration == captured, !self.dragging else { return }
            self.moveIndicator(to: self.physicalAlignment(for: self.selectedIndex),interactive: false)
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
        barFrame = CGRect(x: Self.horizontalPadding, y: originY, width: width, height: height)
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
        if lastDirection != effectiveUserInterfaceLayoutDirection {
            lastDirection = effectiveUserInterfaceLayoutDirection
            moveIndicator(to: physicalAlignment(for: selectedIndex),interactive: false)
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

    internal func beginInteraction(at point: CGPoint) {
        guard isEnabled, isActive, !inactive, point.x.isFinite, point.y.isFinite else { return }
        gestureGeneration &+= 1
        down = true; dragging = false
        startPoint = point; previousPoint = point; previousTime = elementMotion.timeSource(); pointerVelocity = 0
        setIntensity(1)
        // Use the reference's hybrid timing: immediate press/pill preview,
        // one committed request at tap-up or drag resolution. A long press
        // that turns into a drag must not create an earlier host selection.
        moveIndicator(to: physicalAlignment(for: logicalIndex(at: point)),interactive: true)
    }
    internal func moveInteraction(to point: CGPoint) {
        guard down, point.x.isFinite, point.y.isFinite else { return }
        let now = elementMotion.timeSource(), elapsed = now-previousTime
        if elapsed > 0 { pointerVelocity = (point.x-previousPoint.x)/CGFloat(elapsed) }
        let delta = point.x-previousPoint.x
        previousPoint = point; previousTime = now
        if !dragging && abs(point.x-startPoint.x) >= 3 { dragging = true }
        guard dragging else { return }
        dragTarget = alignment(at: point)
        moveIndicator(to: dragTarget,interactive: true)
        setSway(abs(delta) > 4 ? min(0.75,max(-0.75,delta*0.08)) : 0)
    }
    internal func endInteraction(at point: CGPoint) {
        guard down else { return }
        let wasDragging = dragging
        down = false; dragging = false
        if wasDragging {
            let physical = Int(((dragTarget+1)/2*CGFloat(max(0,tabs.count-1))).rounded())
            var target = min(tabs.count-1,max(0,physical))
            let velocity = pointerVelocity/max(1,track.bounds.width)
            if velocity > 0.5 { target = min(tabs.count-1,target+1) }
            else if velocity < -0.5 { target = max(0,target-1) }
            let logical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-target : target
            moveIndicator(to: physicalAlignment(for: logical),interactive: false)
            activateTab(at: logical)
        } else { activateTab(at: logicalIndex(at: startPoint)) }
        setSway(0); reconcileIntensity()
    }
    /// A cancelled pointer drag follows the reference's nearest-tab resolution;
    /// lifecycle/host cancellation uses cancelInteraction() and never commits.
    internal func cancelTrackingInteraction() {
        guard down, dragging, isEnabled, isActive, !inactive, window != nil else { cancelInteraction(); return }
        down = false; dragging = false
        let physical = min(tabs.count-1,max(0,Int(((dragTarget+1)/2*CGFloat(max(0,tabs.count-1))).rounded())))
        let logical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-physical : physical
        moveIndicator(to: physicalAlignment(for: logical),interactive: false)
        activateTab(at: logical); setSway(0); reconcileIntensity()
    }
    /// Cancels transient feedback without creating a user selection.
    public func cancelInteraction() {
        gestureGeneration &+= 1
        down = false; dragging = false
        settleImmediately()
    }
    private func settleImmediately() {
        elementMotion.cancel("glass.position"); elementMotion.cancel("glass.intensity"); elementMotion.cancel("glass.sway")
        indicatorAlignment = physicalAlignment(for: selectedIndex); alignmentTarget = indicatorAlignment; alignmentIsInteractive = false; alignmentVelocity = 0
        pressIntensity = 0; intensityTarget = 0; intensityVelocity = 0
        sway = 0; swayTarget = 0; swayVelocity = 0; render()
    }
    private func moveIndicator(to target: CGFloat, interactive: Bool) {
        guard ready else { return }
        if target == alignmentTarget && interactive == alignmentIsInteractive && elementMotion.contains("glass.position") { return }
        elementMotion.sampleNow(); alignmentTarget = target; alignmentIsInteractive = interactive
        if !canAnimate { indicatorAlignment = target; alignmentVelocity = 0; render(); return }
        let spring = SXXWGlassSpring(from: indicatorAlignment,to: target,velocity: alignmentVelocity,response: interactive ? 0.15 : 0.35,bounce: interactive ? 0.14 : 0.15)
        elementMotion.animate("glass.position",duration: spring.lifetime) { [weak self] fraction in
            guard let self else { return }
            let sample = spring.sample(fraction: fraction)
            self.indicatorAlignment = sample.value; self.alignmentVelocity = sample.velocity
            self.render(); self.reconcileIntensity()
        }
        reconcileIntensity()
    }
    private var canAnimate: Bool { isActive && !inactive && elementMotion.canAnimate }
    private func reconcileIntensity() { setIntensity(canAnimate && (down || dragging || abs(indicatorAlignment-physicalAlignment(for: selectedIndex)) > 0.05) ? 1 : 0) }
    private func setIntensity(_ value: CGFloat) {
        let target: CGFloat = canAnimate ? value : 0
        guard target != intensityTarget else { return }
        // Set the target first: sampling position can re-enter this method
        // when its frame observes the displacement threshold crossing.
        intensityTarget = target; elementMotion.sampleNow()
        let spring = SXXWGlassSpring(from: pressIntensity,to: target,velocity: intensityVelocity,response: 0.3,bounce: 0.15)
        elementMotion.animate("glass.intensity",duration: canAnimate ? spring.lifetime : 0) { [weak self] fraction in
            guard let self else { return }; let sample = spring.sample(fraction: fraction)
            self.pressIntensity = sample.value; self.intensityVelocity = sample.velocity; self.render()
        }
    }
    private func setSway(_ target: CGFloat) {
        guard target != swayTarget else { return }
        swayTarget = target; elementMotion.sampleNow()
        let spring = SXXWGlassSpring(from: sway,to: target,velocity: swayVelocity,response: 0.25,bounce: 0)
        elementMotion.animate("glass.sway",duration: canAnimate ? spring.lifetime : 0) { [weak self] fraction in
            guard let self else { return }; let sample = spring.sample(fraction: fraction)
            self.sway = sample.value; self.swayVelocity = sample.velocity; self.render()
        }
    }
    private func motionAvailabilityChanged() {
        if window == nil || inactive || !isActive { cancelInteraction() }
        else if !elementMotion.canAnimate {
            // Keep a live pointer usable while ending all nonessential feedback.
            indicatorAlignment = dragging ? dragTarget : physicalAlignment(for: selectedIndex)
            alignmentTarget = indicatorAlignment; alignmentIsInteractive = false; alignmentVelocity = 0
            pressIntensity = 0; intensityTarget = 0; intensityVelocity = 0
            sway = 0; swayTarget = 0; swayVelocity = 0; render()
        }
    }
    internal override func motionPreferenceDidChange() { motionAvailabilityChanged() }
    public override func didMoveToWindow() { super.didMoveToWindow(); if ready && window == nil { cancelInteraction() } }
    public override var isHidden: Bool { didSet { if ready && isHidden { cancelInteraction() } } }

    private func render() {
        guard ready, !items.isEmpty else { return }
        let empty = track.bounds.width <= 0 || track.bounds.height <= 0
        track.isHidden = empty; indicator.isHidden = empty; unselectedContent.isHidden = empty; selectedContent.isHidden = empty
        if empty {
            backplate.frame = barFrame; indicatorFrame = .zero
            glow.isHidden = true; contentScales = Array(repeating: 1,count: tabs.count); return
        }
        let intensity = min(1,max(0,pressIntensity)), row = trackRow
        let cellWidth = row.width/CGFloat(tabs.count)
        let x = tabs.count == 1 ? row.midX : row.minX+cellWidth/2+(indicatorAlignment+1)/2*(row.width-cellWidth)
        let rest = CGRect(x: x-cellWidth/2,y: row.minY,width: cellWidth,height: row.height)
        let expanded = rest.insetBy(dx: -12*intensity,dy: -8*intensity)
        let distortion = canAnimate ? min(1,abs(alignmentVelocity)/10)*0.8 : 0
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
        contentScales = items.indices.map { index in
            let physical = effectiveUserInterfaceLayoutDirection == .rightToLeft ? tabs.count-1-index : index
            let pillIndex = tabs.count == 1 ? 0 : (indicatorAlignment+1)/2*CGFloat(tabs.count-1)
            let distance = abs(pillIndex-CGFloat(physical))
            let t = 1-min(1,max(0,(distance-0.52)/0.36)), proximity = t*t*(3-2*t)
            return 1+0.15*intensity*proximity
        }
        for (index,content) in selectedItems.enumerated() { content.transform = CGAffineTransform(scaleX: contentScales[index],y: contentScales[index]) }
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
                glass.tintColor = (dark ? UIColor.black : UIColor.white).withAlphaComponent(0.22)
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
            selectedItems[index].label.font = font; selectedItems[index].label.textColor = brand; selectedItems[index].icon.tintColor = brand
            selectedItems[index].setNeedsLayout()
        }
        updateAccessibility(); invalidateIntrinsicContentSize(); setNeedsLayout()
    }
}

@MainActor
private final class SXXWGlassTabContent: UIView {
    let icon = UIImageView(), label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame); isUserInteractionEnabled = false; accessibilityElementsHidden = true
        icon.contentMode = .scaleAspectFit; label.textAlignment = .center; label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail; label.adjustsFontForContentSizeCategory = true
        addSubview(icon); addSubview(label)
    }
    convenience init() { self.init(frame: .zero) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    func configure(_ tab: SXXWLiquidGlassTab) { icon.image = tab.icon.withRenderingMode(.alwaysTemplate); label.text = tab.label }
    override func layoutSubviews() {
        super.layoutSubviews()
        let textHeight = ceil(label.font?.lineHeight ?? 14), total = 24+4+textHeight
        let y = (bounds.height-total)/2
        icon.frame = CGRect(x: (bounds.width-24)/2,y: y,width: 24,height: 24)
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
        content.label.textColor = primary; content.icon.tintColor = primary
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
    override func beginTracking(_ touch: UITouch,with event: UIEvent?) -> Bool { owner?.beginInteraction(at: touch.location(in: self)); return true }
    override func continueTracking(_ touch: UITouch,with event: UIEvent?) -> Bool { owner?.moveInteraction(to: touch.location(in: self)); return true }
    override func endTracking(_ touch: UITouch?,with event: UIEvent?) { owner?.endInteraction(at: touch?.location(in: self) ?? .zero) }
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
