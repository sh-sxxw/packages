#if canImport(UIKit)
import UIKit
import SXXWThemeUIKit

/// Native counterparts for hosts that already own the view hierarchy and its constraints.
@MainActor
public enum SXXWSystemElements {
    /// Standalone actions only. Items already sharing a system bar background can stay plain.
    @available(iOS 15.0, *)
    public static func glassButton(prominent: Bool = false) -> UIButton.Configuration {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            return prominent ? .prominentGlass() : .glass()
        }
        #endif
        return prominent ? .filled() : .tinted()
    }

    /// Preserve the host's clipping, layout, shadow and gesture handling.
    public static func applyCard(to view: UIView, backgroundColor: UIColor = SXXWSystemTheme.Colors.card) {
        view.backgroundColor = backgroundColor
        view.layer.cornerRadius = SXXWSystemTheme.Metrics.cornerRadiusL
        view.layer.cornerCurve = .continuous
    }

    /// A native grouped surface with shared padding for a single content view or stack.
    public static func card(content: UIView) -> SXXWCard {
        card(content: content, theme: SXXWSystemTheme.makeTheme())
    }

    /// Keep the card and its embedded elements in the same host scope.
    public static func card(content: UIView, theme: SXXWUIKitTheme) -> SXXWCard {
        let card = SXXWCard(content: content, padding: SXXWSystemTheme.Metrics.cardPadding, theme: theme)
        // A row measured at its natural width may need extra lines after the host constrains it.
        card.setContentHuggingPriority(.defaultLow, for: .vertical)
        card.layer.cornerCurve = .continuous
        return card
    }

    /// The native switch retains UIKit sizing, interaction and accessibility.
    public static func toggle(theme: SXXWUIKitTheme) -> UISwitch {
        SystemToggle(theme: theme)
    }

    /// Text-only state, also suitable for a table's backgroundView. Use SXXWStateView for actions.
    public static func emptyLabel() -> UILabel {
        let label = UILabel()
        label.textColor = SXXWSystemTheme.Colors.secondaryLabel
        label.font = SXXWSystemTheme.Typography.message
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }
}

private final class SystemToggle: UISwitch {
    private let theme: SXXWUIKitTheme
    private var observation: SXXWThemeObservation?

    init(theme: SXXWUIKitTheme) {
        self.theme = theme
        super.init(frame: .zero)
        onTintColor = theme.dynamicComponentColor(.switchOnTrack)
        observation = try? theme.controller.observe(deliverCurrent: false) { [weak self] _ in
            guard let self else { return }
            self.onTintColor = self.theme.dynamicComponentColor(.switchOnTrack)
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init(theme:)") }
}

/// A label with matching drawing and measurement insets, including manual annotation layout.
/// Plain by default so overlays can supply their own colors, typography and shape.
@MainActor
public final class SXXWPaddedLabel: UILabel {
    private let insets = SXXWSystemTheme.Metrics.pillPadding

    public func applyPillStyle(tint: UIColor? = nil) {
        font = SXXWSystemTheme.Typography.pill
        adjustsFontForContentSizeCategory = true
        textAlignment = .center
        layer.cornerRadius = SXXWSystemTheme.Metrics.pillRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true
        textColor = tint ?? SXXWSystemTheme.Colors.secondaryLabel
        backgroundColor = tint?.withAlphaComponent(0.12) ?? SXXWSystemTheme.Colors.secondaryFill
    }

    public override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    public func fittingSize(maxWidth: CGFloat) -> CGSize {
        let size = sizeThatFits(CGSize(width: maxWidth, height: .greatestFiniteMagnitude))
        return CGSize(width: max(0, min(maxWidth, ceil(size.width))), height: ceil(size.height))
    }

    public override func sizeThatFits(_ size: CGSize) -> CGSize {
        let horizontal = insets.left + insets.right
        let vertical = insets.top + insets.bottom
        let textSize = super.sizeThatFits(CGSize(width: max(0, size.width - horizontal),
                                                  height: max(0, size.height - vertical)))
        return CGSize(width: textSize.width + horizontal, height: textSize.height + vertical)
    }

    public override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right,
                      height: size.height + insets.top + insets.bottom)
    }
}
#endif
