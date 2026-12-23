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
#endif
