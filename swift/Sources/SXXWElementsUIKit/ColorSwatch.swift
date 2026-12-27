#if canImport(UIKit)
import UIKit

/// Displays a host-provided backgroundColor. The enclosing row owns interaction and accessibility.
@MainActor
public final class SXXWColorSwatch: SXXWElementView {
    public enum Border {
        case none
        case outline(UIColor? = nil)
        case selected(UIColor? = nil)
    }

    public var border: Border { didSet { refreshTheme() } }
    private let cornerRadius: CGFloat?

    public init(border: Border = .outline(), cornerRadius: CGFloat? = nil, theme: SXXWUIKitTheme? = nil) {
        self.border = border
        self.cornerRadius = cornerRadius
        super.init(theme: theme)
        isUserInteractionEnabled = false
        layer.cornerCurve = .continuous
        refreshTheme()
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }

    public override func applyTheme(_ t: SXXWResolvedTheme) {
        let color: UIColor?
        let width: CGFloat
        switch border {
        case .none:
            color = nil
            width = 0
        case .outline(let explicit):
            color = explicit ?? t.color(.borderPrimary)
            width = 1
        case .selected(let explicit):
            color = explicit ?? t.color(.brandDefault)
            width = 2
        }
        sxxwWithoutLayerActions {
            layer.cornerRadius = cornerRadius ?? (try! t.radius("r8"))
            layer.borderWidth = width
            layer.borderColor = color?.resolvedColor(with: t.traits).cgColor
        }
    }
}
#endif
