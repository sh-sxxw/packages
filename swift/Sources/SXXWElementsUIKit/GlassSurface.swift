#if canImport(UIKit)
import UIKit
import SXXWThemeUIKit

/// One floating layer. Add controls to contentView, leaving system bars and grouped content untouched.
@MainActor
open class SXXWGlassSurface: UIVisualEffectView {
    private let fallback: UIBlurEffect.Style
    private let glassTint: UIColor?
    private let opaqueColor: UIColor
    public var materialMode: SXXWGlassMaterialMode {
        didSet { if oldValue != materialMode { updateMaterial() } }
    }

    public init(fallback: UIBlurEffect.Style = .systemThinMaterial, glassTint: UIColor? = nil,
                opaqueColor: UIColor = .secondarySystemBackground, cornerRadius: CGFloat = 0,
                materialMode: SXXWGlassMaterialMode = .automatic) {
        self.fallback = fallback
        self.glassTint = glassTint
        self.opaqueColor = opaqueColor
        self.materialMode = materialMode
        super.init(effect: nil)
        if cornerRadius > 0 { surfaceCornerRadius = cornerRadius }
        updateMaterial()
        NotificationCenter.default.addObserver(self, selector: #selector(updateMaterial),
            name: UIAccessibility.reduceTransparencyStatusDidChangeNotification, object: nil)
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init(fallback:...)") }

    internal var surfaceCornerRadius: CGFloat {
        get { layer.cornerRadius }
        set {
            layer.cornerCurve = .continuous
            layer.cornerRadius = newValue
            clipsToBounds = true
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                cornerConfiguration = .uniformCorners(radius: .fixed(newValue))
            }
            #endif
        }
    }

    @objc private func updateMaterial() {
        if materialMode == .opaque || UIAccessibility.isReduceTransparencyEnabled {
            effect = nil
            backgroundColor = opaqueColor
        } else {
            backgroundColor = .clear
            effect = SXXWSystemTheme.floatingEffect(fallback: fallback, tintColor: glassTint,
                                                     prefersGlass: materialMode == .automatic)
        }
    }
}

#if os(iOS)
/// A single background behind the entire presentation, including navigation transitions.
/// Keep child pages and scroll views clear. The host still owns the detents and dismissal.
@available(iOS 15.0, *)
extension SXXWSystemElements {
    public static func applySheetBackground(to sheet: UISheetPresentationController) {
        let controller = sheet.presentedViewController
        controller.loadViewIfNeeded()
        guard let root = controller.viewIfLoaded else { return }
        root.backgroundColor = .clear
        guard !root.subviews.contains(where: { $0 is SheetSurface }) else { return }
        let surface = SheetSurface(fallback: .systemMaterial,
                                   glassTint: .systemBackground.withAlphaComponent(0.32),
                                   opaqueColor: .systemGroupedBackground)
        #if compiler(>=6.2.1) && !targetEnvironment(macCatalyst)
        if #available(iOS 26.1, *) {
            // Keep UIKit's large detent from filling the space behind the glass with a solid color.
            // The surface itself provides the blur over a clear root at every detent.
            sheet.backgroundEffect = surface.effect
        }
        #endif
        surface.isUserInteractionEnabled = false
        surface.translatesAutoresizingMaskIntoConstraints = false
        root.insertSubview(surface, at: 0)
        // A scroll view may itself be the presented controller's root view.
        let frame = (root as? UIScrollView)?.frameLayoutGuide
        NSLayoutConstraint.activate([
            surface.topAnchor.constraint(equalTo: frame?.topAnchor ?? root.topAnchor),
            surface.bottomAnchor.constraint(equalTo: frame?.bottomAnchor ?? root.bottomAnchor),
            surface.leadingAnchor.constraint(equalTo: frame?.leadingAnchor ?? root.leadingAnchor),
            surface.trailingAnchor.constraint(equalTo: frame?.trailingAnchor ?? root.trailingAnchor),
        ])
    }
}

private final class SheetSurface: SXXWGlassSurface {}
#endif
#endif
