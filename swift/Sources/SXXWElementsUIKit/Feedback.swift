#if canImport(UIKit)
import UIKit

/// Generic indeterminate progress; no request, percentage or completion ownership.
@MainActor
public final class SXXWProgress: SXXWElementView {
    public var isAnimating = true { didSet { updateAnimation() } }
    public var diameter: CGFloat = 24 { didSet { precondition(diameter.isFinite && diameter > 0); invalidateIntrinsicContentSize(); setNeedsLayout() } }
    private let ring = CAShapeLayer()
    private var tokens: [NSObjectProtocol] = []
    private var isInBackground = false
    public init(accessibleName: String, theme: SXXWUIKitTheme? = nil) {
        super.init(theme: theme)
        isAccessibilityElement = true; accessibilityLabel = accessibleName; accessibilityTraits = .updatesFrequently
        layer.addSublayer(ring); ring.fillColor = UIColor.clear.cgColor; ring.lineWidth = 2.4; ring.lineCap = .round
        tokens.append(NotificationCenter.default.addObserver(forName: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.updateAnimation() } })
        tokens.append(NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.isInBackground = true; self?.updateAnimation() } })
        tokens.append(NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.isInBackground = false; self?.updateAnimation() } })
        refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    deinit { tokens.forEach(NotificationCenter.default.removeObserver) }
    public override var intrinsicContentSize: CGSize { CGSize(width: diameter, height: diameter) }
    public override func layoutSubviews() {
        super.layoutSubviews(); sxxwWithoutLayerActions {
            ring.frame = bounds
            ring.path = UIBezierPath(arcCenter: CGPoint(x: bounds.midX,y: bounds.midY),radius: max(0,min(bounds.width,bounds.height)/2-2),startAngle: 0,endAngle: .pi*1.5,clockwise: true).cgPath
        }
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) { sxxwWithoutLayerActions { ring.strokeColor = t.color(.brandDefault).cgColor }; updateAnimation() }
    public override func didMoveToWindow() { super.didMoveToWindow(); updateAnimation() }
    internal override func motionPreferenceDidChange() { updateAnimation() }
    private func updateAnimation() {
        if isAnimating && window != nil && !isInBackground && !sxxwIsMotionReduced(for: self) {
            guard ring.animation(forKey: "rotation") == nil else { return }
            let animation = CABasicAnimation(keyPath: "transform.rotation.z"); animation.fromValue = 0; animation.toValue = Double.pi * 2; animation.duration = 1; animation.repeatCount = .infinity
            ring.add(animation, forKey: "rotation")
        } else { ring.removeAnimation(forKey: "rotation") }
    }
}

@MainActor
public final class SXXWSkeleton: SXXWElementView {
    private let shimmer = CAGradientLayer()
    private var phase: CGFloat?
    internal var shimmerPhase: CGFloat? { phase }
    public var animates = true { didSet { updateClock() } }
    public init(width: CGFloat? = nil, height: CGFloat = 16, theme: SXXWUIKitTheme? = nil) {
        super.init(theme: theme)
        precondition(height.isFinite && height > 0)
        heightAnchor.constraint(equalToConstant: height).isActive = true
        if let width { precondition(width.isFinite && width > 0); widthAnchor.constraint(equalToConstant: width).isActive = true }
        isUserInteractionEnabled = false; accessibilityElementsHidden = true; clipsToBounds = true
        shimmer.startPoint = CGPoint(x: 0,y: 0.5); shimmer.endPoint = CGPoint(x: 1,y: 0.5)
        layer.addSublayer(shimmer)
        elementMotion.onAvailabilityChanged = { [weak self] in self?.updateClock() }
        refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        backgroundColor = t.color(.backgroundControl); layer.cornerRadius = 4
        let shine = UIColor.white.withAlphaComponent(t.appearance == .dark ? 0.07 : 0.7)
        sxxwWithoutLayerActions { shimmer.colors = [shine.withAlphaComponent(0).cgColor,shine.cgColor,shine.withAlphaComponent(0).cgColor] }
    }
    internal func setShimmerPhase(_ phase: CGFloat?) { self.phase = animates && !sxxwIsMotionReduced(for: self) ? phase : nil; sxxwWithoutLayerActions { shimmer.isHidden = self.phase == nil }; setNeedsLayout() }
    public override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        shimmer.frame = CGRect(x: bounds.width * (2 * (phase ?? 0) - 1),y: 0,width: bounds.width,height: bounds.height)
        CATransaction.commit()
    }
    public override func didMoveToWindow() { super.didMoveToWindow(); updateClock() }
    private func updateClock() {
        var ancestor = superview
        while let view = ancestor {
            if view is SXXWSkeletonView { elementMotion.cancel("shimmer"); if !animates || sxxwIsMotionReduced(for: self) { setShimmerPhase(nil) }; return }
            ancestor = view.superview
        }
        if animates && elementMotion.canAnimate {
            if !elementMotion.contains("shimmer") { elementMotion.animate("shimmer", duration: 1.4, repeats: true) { [weak self] in self?.setShimmerPhase($0) } }
        } else { elementMotion.cancel("shimmer"); setShimmerPhase(nil) }
    }
}

/// Retains content while loading isolates editing, pointer input and accessibility.
/// Descendant blocks share one shimmer clock; ready content crossfades for 180ms.
@MainActor
public final class SXXWSkeletonView: SXXWElementView {
    public let content: UIView
    public let skeleton: UIView
    public var isLoading: Bool { didSet { if isLoading != oldValue { updateLoading() } } }
    public var animates = true { didSet { if !animates { elementMotion.cancel("content", finish: true) }; updateAnimation() } }
    private var priorInteraction = true
    private var priorAXHidden = false
    private var configured = false
    internal private(set) var contentProgress: CGFloat = 1
    public init(isLoading: Bool, skeleton: UIView, content: UIView, theme: SXXWUIKitTheme? = nil) {
        self.isLoading = isLoading; self.skeleton = skeleton; self.content = content
        super.init(theme: theme)
        skeleton.isUserInteractionEnabled = false; skeleton.accessibilityElementsHidden = true
        elementMotion.onAvailabilityChanged = { [weak self] in self?.updateAnimation() }
        priorInteraction = content.isUserInteractionEnabled; priorAXHidden = content.accessibilityElementsHidden
        updateLoading()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateLoading() {
        elementMotion.cancel("content")
        if isLoading {
            priorInteraction = content.isUserInteractionEnabled; priorAXHidden = content.accessibilityElementsHidden
            content.endEditing(true); content.isHidden = true; content.isUserInteractionEnabled = false; content.accessibilityElementsHidden = true
            content.removeFromSuperview(); contentProgress = 0; content.alpha = 1
            if skeleton.superview !== self { pin(skeleton,in: self) }
            skeleton.isHidden = false; skeleton.alpha = 1
        } else {
            content.isHidden = false; content.isUserInteractionEnabled = priorInteraction; content.accessibilityElementsHidden = priorAXHidden
            if content.superview !== self { pin(content,in: self) }
            let transition = configured && animates
            elementMotion.animate("content", duration: transition ? 0.18 : 0, frame: { [weak self] p in
                self?.contentProgress = p; self?.content.alpha = p; self?.skeleton.alpha = 1-p
            }, completion: { [weak self] in
                guard let self, !self.isLoading else { return }
                self.skeleton.removeFromSuperview(); self.skeleton.isHidden = true; self.skeleton.alpha = 1; self.updateAnimation()
            })
        }
        configured = true; updateAnimation(); invalidateIntrinsicContentSize()
    }
    public override var intrinsicContentSize: CGSize { (isLoading ? skeleton : content).systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) }
    public override func didMoveToWindow() { super.didMoveToWindow(); updateAnimation() }
    private func applyPhase(_ phase: CGFloat?, to view: UIView) {
        if let block = view as? SXXWSkeleton { block.setShimmerPhase(phase) }
        for child in view.subviews { applyPhase(phase,to: child) }
    }
    private func updateAnimation() {
        if (isLoading || contentProgress < 1) && animates && elementMotion.canAnimate {
            if !elementMotion.contains("shimmer") { elementMotion.animate("shimmer", duration: 1.4, repeats: true) { [weak self] p in guard let self else { return }; self.applyPhase(p,to: self.skeleton) } }
        } else { elementMotion.cancel("shimmer"); applyPhase(nil,to: skeleton) }
    }
}
#endif
