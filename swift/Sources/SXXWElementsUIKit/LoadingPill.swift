#if canImport(UIKit)
import UIKit

/// Nonblocking progress over existing content. The host owns the task and the placement.
@MainActor
public final class SXXWLoadingPill: SXXWElementView {
    private let surface = SXXWGlassSurface()
    private let row = UIStackView()
    private let label = UILabel()
    private let progress: SXXWProgress
    private let displayDelay: TimeInterval
    private var pendingShow: DispatchWorkItem?

    /// Supply a localized message to show the pill. Setting nil cancels a pending show or hides it.
    public var message: String? {
        didSet {
            guard message != oldValue else { return }
            if let message {
                label.text = message
                accessibilityLabel = message
                // A change of task updates the text without restarting the delay or fade.
                guard oldValue == nil else { return }
                if displayDelay > 0 && isHidden {
                    let work = DispatchWorkItem { [weak self] in
                        self?.pendingShow = nil
                        self?.setVisible(true)
                    }
                    pendingShow = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + displayDelay, execute: work)
                } else {
                    setVisible(true)
                }
            } else {
                pendingShow?.cancel()
                pendingShow = nil
                if !isHidden { setVisible(false) }
            }
        }
    }

    public init(theme: SXXWUIKitTheme, displayDelay: TimeInterval = 0) {
        precondition(displayDelay.isFinite && displayDelay >= 0)
        self.displayDelay = displayDelay
        progress = SXXWProgress(accessibleName: "", theme: theme)
        super.init(theme: theme)
        isHidden = true
        alpha = 0
        isUserInteractionEnabled = false
        isAccessibilityElement = true
        accessibilityTraits = [.staticText, .updatesFrequently]
        clipsToBounds = true
        pin(surface, in: self)
        progress.isAnimating = false
        progress.isAccessibilityElement = false
        progress.setContentCompressionResistancePriority(.required, for: .horizontal)
        label.numberOfLines = 0
        row.alignment = .center
        row.isLayoutMarginsRelativeArrangement = true
        row.addArrangedSubview(progress)
        row.addArrangedSubview(label)
        pin(row, in: self)
        refreshTheme()
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init(theme:displayDelay:)") }

    public override func applyTheme(_ t: SXXWResolvedTheme) {
        progress.setTheme(theme)
        progress.diameter = t.controlIconSize
        label.font = t.font(.labelLarge)
        label.textColor = t.color(.contentPrimary)
        let padding = (try? t.spacing("s6")) ?? 6
        row.directionalLayoutMargins = .init(top: padding, leading: (try? t.spacing("s12")) ?? 12,
                                             bottom: padding, trailing: (try? t.spacing("s14")) ?? 14)
        row.spacing = (try? t.spacing("itemGap")) ?? 8
        layer.cornerRadius = (try? t.radius("r16")) ?? 16
        surface.surfaceCornerRadius = layer.cornerRadius
    }

    private func setVisible(_ visible: Bool) {
        let now = elementMotion.timeSource()
        elementMotion.step(at: now)
        if visible {
            isHidden = false
            progress.isAnimating = true
        }
        let start = alpha
        elementMotion.animate("visibility", duration: visible ? 0.2 : 0.25, startingAt: now, frame: { [weak self] p in
            self?.alpha = SXXWMotionTiming.lerp(start, visible ? 1 : 0, SXXWMotionCurve.easeInOut.value(p))
        }, completion: { [weak self] in
            if !visible {
                self?.isHidden = true
                self?.progress.isAnimating = false
            }
        })
    }
}
#endif
