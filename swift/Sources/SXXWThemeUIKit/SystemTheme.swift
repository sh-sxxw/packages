#if canImport(UIKit)
import UIKit
import SXXWThemeCore

/// Opt-in UIKit roles for native grouped screens. Colors remain dynamic in the owning window.
/// This namespace stores no active theme, preferences or references to views.
public enum SXXWSystemTheme {
    public enum Colors {
        public static var background: UIColor { .systemBackground }
        public static var secondaryBackground: UIColor { .secondarySystemBackground }
        public static var groupedBackground: UIColor { .systemGroupedBackground }
        public static var card: UIColor { .secondarySystemGroupedBackground }
        public static var label: UIColor { .label }
        public static var secondaryLabel: UIColor { .secondaryLabel }
        public static var tertiaryLabel: UIColor { .tertiaryLabel }
        public static var separator: UIColor { .separator }
        public static var tint: UIColor { .systemBlue }
        public static var warning: UIColor { .systemOrange }
        public static var danger: UIColor { .systemRed }
        public static var success: UIColor { .systemGreen }
        public static var secondaryFill: UIColor { .secondarySystemFill }
    }

    public enum Typography {
        public static var largeTitle: UIFont { title(.largeTitle) }
        public static var title2: UIFont { title(.title2) }
        public static var title3: UIFont { title(.title3) }
        public static var headline: UIFont { .preferredFont(forTextStyle: .headline) }
        public static var body: UIFont { .preferredFont(forTextStyle: .body) }
        public static var callout: UIFont { .preferredFont(forTextStyle: .callout) }
        public static var subheadline: UIFont { .preferredFont(forTextStyle: .subheadline) }
        public static var footnote: UIFont { .preferredFont(forTextStyle: .footnote) }
        public static var caption1: UIFont { .preferredFont(forTextStyle: .caption1) }

        // Fixed-height rows and chart labels use the unscaled roles. Multiline messages
        // and badges use UIFontMetrics and opt in to content-size updates in Elements.
        public static var rowTitle: UIFont { .systemFont(ofSize: 17, weight: .semibold) }
        public static var rowEmphasis: UIFont { .systemFont(ofSize: 16, weight: .semibold) }
        public static var subtitle: UIFont { .systemFont(ofSize: 14) }
        public static var metadata: UIFont { .systemFont(ofSize: 13) }
        public static var pill: UIFont {
            UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .medium))
        }
        public static var message: UIFont {
            UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: subtitle)
        }

        private static func title(_ style: UIFont.TextStyle) -> UIFont {
            let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
                .addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.semibold]])
            return UIFont(descriptor: descriptor, size: 0)
        }
    }

    public enum Metrics {
        public static let cornerRadiusS = value("radius.r10")
        public static let cornerRadiusM = value("radius.r12")
        public static let cornerRadiusL = value("radius.r16")
        public static let pillRadius = value("radius.r6")
        public static let spacingXS = value("spacing.s4")
        public static let spacingS = value("spacing.s8")
        public static let spacingM = value("spacing.s12")
        public static let pageInset = value("spacing.s16")
        public static let cardPadding = value("spacing.s14")
        public static let pillPadding = UIEdgeInsets(top: spacingXS, left: spacingS, bottom: spacingXS, right: spacingS)

        private static func value(_ key: String) -> CGFloat { CGFloat(SXXWTokenData.scalars[key]!) }
    }

    /// A fresh effect for a floating surface. The owning view handles Reduce Transparency.
    @MainActor public static func floatingEffect(fallback: UIBlurEffect.Style = .systemThinMaterial,
                                                  tintColor: UIColor? = nil,
                                                  prefersGlass: Bool = true) -> UIVisualEffect {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *), prefersGlass {
            let glass = UIGlassEffect(style: .regular)
            glass.tintColor = tintColor
            return glass
        }
        #endif
        return UIBlurEffect(style: fallback)
    }

    /// Create a scope for themed controls embedded in a system-styled hierarchy.
    /// A host that already sets window.overrideUserInterfaceStyle should leave the mode at .system.
    @MainActor public static func makeTheme() -> SXXWUIKitTheme {
        SXXWUIKitTheme(configuration: configuration)
    }

    /// Resolve the host's dynamic colors for each appearance, then apply its shared style.
    /// Use withOverrides(_:for:) for additional per-appearance adjustments.
    @MainActor public static func configuration(tint: UIColor, onTint: UIColor,
                                                style: SXXWThemeOverrides = .empty) throws -> SXXWThemeConfiguration {
        try SXXWThemeConfiguration(
            light: overrides(for: .light, tint: tint, onTint: onTint).merging(style),
            dark: overrides(for: .dark, tint: tint, onTint: onTint).merging(style)
        )
    }

    @MainActor private static let configuration = SXXWThemeConfiguration(
        light: overrides(for: .light), dark: overrides(for: .dark)
    )

    @MainActor private static func overrides(for style: UIUserInterfaceStyle, tint: UIColor = Colors.tint,
                                             onTint: UIColor? = nil) -> SXXWThemeOverrides {
        let traits = UITraitCollection(userInterfaceStyle: style)
        var roles: [SXXWColorToken: UIColor] = [
            .backgroundPage: Colors.groupedBackground, .backgroundCard: Colors.card,
            .contentPrimary: Colors.label, .contentSecondary: Colors.secondaryLabel,
            .contentTertiary: Colors.tertiaryLabel, .brandDefault: tint,
            .borderPrimary: Colors.separator, .borderCard: Colors.separator
        ]
        roles[.brandDefaultInk] = onTint
        var colors: [String: SXXWColor] = [:]
        for (token, color) in roles {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            guard color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a) else { continue }
            func channel(_ value: CGFloat) -> Double { Double(min(1, max(0, value))) }
            colors[token.rawValue] = try? SXXWColor(red: channel(r), green: channel(g), blue: channel(b), alpha: channel(a))
        }
        var components: [String: SXXWColor] = [:]
        components[SXXWComponentColorToken.datePickerEndpointForeground.rawValue] = colors[SXXWColorToken.brandDefaultInk.rawValue]
        return try! SXXWThemeOverrides(colors: colors, componentColors: components, scalars: [
            "radius.card": Double(Metrics.cornerRadiusL), "radius.badge": Double(Metrics.pillRadius),
            "spacing.pageHorizontal": Double(Metrics.pageInset), "typography.labelMedium.size": 13,
            "typography.labelMedium.weight": 500
        ])
    }
}
#endif
