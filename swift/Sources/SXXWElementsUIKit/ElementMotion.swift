#if canImport(UIKit)
import UIKit

@MainActor internal protocol SXXWMotionPreferenceProviding: AnyObject { var prefersReducedMotion: Bool { get } }
@MainActor internal func sxxwIsMotionReduced(for owner: UIView) -> Bool {
    if UIAccessibility.isReduceMotionEnabled { return true }
    var node: UIView? = owner
    while let view = node {
        if (view as? SXXWMotionPreferenceProviding)?.prefersReducedMotion == true || (view.next as? SXXWMotionPreferenceProviding)?.prefersReducedMotion == true { return true }
        node = view.superview
    }
    return false
}
@MainActor internal func sxxwNotifyMotionPreference(in owner: UIView) {
    (owner as? SXXWElementView)?.notifyMotionPreference()
    (owner as? SXXWElementControl)?.notifyMotionPreference()
    for child in owner.subviews { sxxwNotifyMotionPreference(in: child) }
}

@MainActor
private final class SXXWDisplayLinkTarget: NSObject {
    weak var motion: SXXWElementMotion?
    @objc func tick(_ link: CADisplayLink) { motion?.displayTick(link) }
}

/// One short-lived display clock per active element, with independent channels.
/// Channels set final model values; stop/teardown never leaves retained animations.
@MainActor
internal final class SXXWElementMotion: NSObject {
    private struct Channel {
        var generation: UInt64
        var started: CFTimeInterval
        var duration: CFTimeInterval
        var repeats: Bool
        var frame: (CGFloat) -> Void
        var completion: (() -> Void)?
    }
    private weak var owner: UIView?
    private var channels: [String: Channel] = [:]
    private var generation: UInt64 = 0
    private var link: CADisplayLink?
    private var hasUnpresentedSample = false
    private let proxy = SXXWDisplayLinkTarget()
    private var background = false
    var onAvailabilityChanged: (() -> Void)?
    var onFrameSampled: ((CFTimeInterval) -> Void)?
    internal var reducedMotionOverride: Bool?
    internal var timeSource: () -> CFTimeInterval = { CACurrentMediaTime() }
    internal var automaticallyTicks = true { didSet { link?.isPaused = !automaticallyTicks } }
    var canAnimate: Bool { owner?.window != nil && !background && !(reducedMotionOverride ?? owner.map(sxxwIsMotionReduced(for:)) ?? UIAccessibility.isReduceMotionEnabled) }
    init(owner: UIView) {
        self.owner = owner; super.init(); proxy.motion = self
        NotificationCenter.default.addObserver(self, selector: #selector(preferenceChanged), name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(enteredBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(enteredForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
    }
    deinit { link?.invalidate(); NotificationCenter.default.removeObserver(self) }
    func animate(_ key: String, duration: TimeInterval, repeats: Bool = false, startingAt sampledTime: CFTimeInterval? = nil,
                 frame: @escaping (CGFloat) -> Void, completion: (() -> Void)? = nil) {
        if sampledTime == nil { sampleNow() }
        cancel(key)
        guard canAnimate && duration > 0 else { frame(1); completion?(); return }
        generation &+= 1
        channels[key] = Channel(generation: generation, started: sampledTime ?? timeSource(), duration: duration, repeats: repeats, frame: frame, completion: completion)
        frame(0)
        if automaticallyTicks && link == nil { let value = CADisplayLink(target: proxy, selector: #selector(SXXWDisplayLinkTarget.tick(_:))); value.add(to: .main, forMode: .common); link = value }
    }
    func cancel(_ key: String, finish: Bool = false) {
        guard let channel = channels.removeValue(forKey: key) else { return }
        if channels.isEmpty && !hasUnpresentedSample { link?.invalidate(); link = nil }
        if finish { channel.frame(1); channel.completion?() }
    }
    func contains(_ key: String) -> Bool { channels[key] != nil }
    func sampleNow() { if !channels.isEmpty || hasUnpresentedSample { step(at: timeSource()) } }
    func displayTick(_ link: CADisplayLink) {
        // The batched renderer also samples on input. Use the same clock for
        // both so a tick can't rewind a more recent touch sample.
        step(at: onFrameSampled == nil ? link.timestamp : timeSource())
    }
    func step(at time: CFTimeInterval, presentsFrame: Bool = true) {
        guard !channels.isEmpty || hasUnpresentedSample else { return }
        for (key, channel) in Array(channels) {
            guard channels[key]?.generation == channel.generation else { continue }
            let elapsed = max(0, time-channel.started)
            if channel.repeats { channel.frame(CGFloat((elapsed/channel.duration).truncatingRemainder(dividingBy: 1))) }
            else if elapsed >= channel.duration { channels.removeValue(forKey: key); channel.frame(1); channel.completion?() }
            else { channel.frame(CGFloat(elapsed/channel.duration)) }
        }
        // A touch sample can finish the final channel before the next tick.
        // Keep that tick alive to present the final values once.
        guard presentsFrame else { hasUnpresentedSample = true; return }
        hasUnpresentedSample = false
        if channels.isEmpty { link?.invalidate(); link = nil }
        onFrameSampled?(time)
    }
    func finishAll() {
        let pending = Array(channels.values); channels.removeAll(); link?.invalidate(); link = nil
        hasUnpresentedSample = false
        pending.forEach { $0.frame(1); $0.completion?() }
    }
    func windowChanged() { if !canAnimate { finishAll() }; onAvailabilityChanged?() }
    func ownerPreferenceChanged() { preferenceChanged() }
    @objc private func preferenceChanged() { if !canAnimate { finishAll() }; onAvailabilityChanged?() }
    @objc private func enteredBackground() { background = true; finishAll(); onAvailabilityChanged?() }
    @objc private func enteredForeground() { background = false; onAvailabilityChanged?() }
}

@MainActor
internal func sxxwWithoutLayerActions(_ update: () -> Void) {
    CATransaction.begin(); CATransaction.setDisableActions(true); update(); CATransaction.commit()
}
internal func sxxwMixColor(_ from: UIColor, _ to: UIColor, _ fraction: CGFloat) -> UIColor {
    var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
    var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
    from.getRed(&ar, green: &ag, blue: &ab, alpha: &aa); to.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
    let p = min(1,max(0,fraction))
    if p == 0 { return from }; if p == 1 { return to }
    return UIColor(red: SXXWMotionTiming.lerp(ar,br,p), green: SXXWMotionTiming.lerp(ag,bg,p), blue: SXXWMotionTiming.lerp(ab,bb,p), alpha: SXXWMotionTiming.lerp(aa,ba,p))
}
#endif
