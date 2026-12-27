#if canImport(UIKit)
import UIKit
import Combine
import CoreText
@_exported import SXXWThemeCore

public enum SXXWTextRole: String, CaseIterable {
    case displayLarge, displayMedium, displaySmall
    case headlineLarge, headlineMedium, headlineSmall
    case titleLarge, titleMedium, titleSmall
    case bodyLarge, bodyMedium, bodySmall
    case labelLarge, labelMedium, labelSmall

    internal var textStyle: UIFont.TextStyle {
        switch self {
        case .displayLarge, .displayMedium, .displaySmall: return .largeTitle
        case .headlineLarge, .headlineMedium, .headlineSmall: return .title1
        case .titleLarge: return .title2
        case .titleMedium, .titleSmall: return .headline
        case .bodyLarge: return .body
        case .bodyMedium: return .callout
        case .bodySmall: return .footnote
        case .labelLarge: return .subheadline
        case .labelMedium, .labelSmall: return .caption1
        }
    }
}

/// A resolved value snapshot. Resolve again for the current trait environment when it changes.
/// Scalar values are design units (points); fonts alone apply Dynamic Type scaling.
public struct SXXWResolvedTheme {
    public let appearance: SXXWThemeAppearance
    public let configuration: SXXWThemeConfiguration
    public let traits: UITraitCollection
    private let inherited: SXXWThemeOverrides
    private let local: SXXWThemeOverrides

    internal init(configuration: SXXWThemeConfiguration, traits: UITraitCollection, local: SXXWThemeOverrides) {
        self.configuration = configuration
        self.traits = traits
        self.appearance = configuration.appearance(system: traits.userInterfaceStyle == .dark ? .dark : .light)
        self.inherited = configuration.overrides(for: appearance)
        self.local = local
    }

    public func rgba(_ token: SXXWColorToken) -> SXXWColor {
        if let value = local.colors[token.rawValue] ?? inherited.colors[token.rawValue] { return value }
        let derived = appearance == .dark ? SXXWTokenData.darkDerivedColors : SXXWTokenData.lightDerivedColors
        if let expression = derived[token.rawValue] { return resolve(expression) }
        let values = (appearance == .dark ? SXXWTokenData.darkColors : SXXWTokenData.lightColors)[token.rawValue]!
        return try! SXXWColor(red: values[0] / 255, green: values[1] / 255,
                              blue: values[2] / 255, alpha: values[3])
    }

    public func color(_ token: SXXWColorToken) -> UIColor { UIColor(rgba(token)) }

    public func componentRGBA(_ token: SXXWComponentColorToken) -> SXXWColor {
        if let value = local.componentColors[token.rawValue] ?? inherited.componentColors[token.rawValue] { return value }
        let values = appearance == .dark ? SXXWTokenData.darkComponentColors : SXXWTokenData.lightComponentColors
        return resolve(values[token.rawValue]!)
    }

    public func componentColor(_ token: SXXWComponentColorToken) -> UIColor { UIColor(componentRGBA(token)) }

    public func semanticRGBA(_ key: String) throws -> SXXWColor {
        if let value = local.semanticColors[key] ?? inherited.semanticColors[key] { return value }
        let values = appearance == .dark ? SXXWTokenData.darkSemanticColors : SXXWTokenData.lightSemanticColors
        guard let expression = values[key] else { throw SXXWThemeError.unknownToken(key) }
        return resolve(expression)
    }

    public func semanticColor(_ key: String) throws -> UIColor { UIColor(try semanticRGBA(key)) }

    public func scalar(_ key: String) throws -> Double {
        guard let standard = SXXWTokenData.scalars[key] else {
            throw SXXWThemeError.unknownToken(key)
        }
        if let explicit = local.scalars[key] ?? inherited.scalars[key] { return explicit }
        let parts = key.split(separator: ".")
        guard parts.count == 3, parts[0] == "typography",
              let role = SXXWTextRole(rawValue: String(parts[1])) else { return standard }

        let foundation: String
        switch parts[2] {
        case "size": foundation = "font.size.s\(Int(standard))"
        case "weight":
            let group = role.rawValue.hasPrefix("body") || role.rawValue.hasPrefix("label") ? "body" : "heading"
            foundation = "font.weight.\(group)"
        case "lineHeight": foundation = "font.lineHeight.tight"
        default: return standard
        }
        return try scalar(foundation)
    }

    public var controlHeight: CGFloat { CGFloat(try! scalar("control.height")) }
    public var controlIconSize: CGFloat { CGFloat(try! scalar("control.iconSize")) }
    public func spacing(_ name: String = "base") throws -> CGFloat { CGFloat(try scalar("spacing.\(name)")) }
    public func radius(_ name: String) throws -> CGFloat { CGFloat(try scalar("radius.\(name)")) }
    public func circularRadius(forSide side: CGFloat) throws -> CGFloat {
        guard side.isFinite, side >= 0 else { throw SXXWThemeError.invalidScalar("circle side") }
        return side * (try radius("circle"))
    }
    public func duration(_ name: String = "base") throws -> TimeInterval { try scalar("motion.duration.\(name)") / 1000 }
    public func breakpoint(_ name: String) throws -> CGFloat { CGFloat(try scalar("breakpoint.\(name)")) }

    public func widthClass(for width: CGFloat) -> String {
        if width <= (try! breakpoint("mobile")) { return "mobile" }
        if width <= (try! breakpoint("tablet")) { return "tablet" }
        if width <= (try! breakpoint("desktop")) { return "desktop" }
        return "wide"
    }

    public func fontSize(_ role: SXXWTextRole) -> CGFloat {
        CGFloat(try! scalar("typography.\(role.rawValue).size"))
    }

    /// The role maps to UIKit's scaling curve; no SwiftUI second scaling is needed.
    public func font(_ role: SXXWTextRole, scaled: Bool = true) -> UIFont {
        let size = fontSize(role)
        let weightValue = try! scalar("typography.\(role.rawValue).weight")
        let weights: [UIFont.Weight] = [.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black]
        let weight = weights[max(0, min(8, Int((weightValue / 100).rounded()) - 1))]
        let base: UIFont
        if let family = configuration.fontFamily, let custom = UIFont(name: family, size: size) {
            var descriptor = custom.fontDescriptor.addingAttributes([
                .traits: [UIFontDescriptor.TraitKey.weight: weight.rawValue],
            ])
            if let axes = CTFontCopyVariationAxes(custom) as? [[String: Any]],
               let axis = axes.first(where: {
                   ($0[kCTFontVariationAxisIdentifierKey as String] as? NSNumber)?.uint32Value == 0x77676874
               }),
               let minimum = axis[kCTFontVariationAxisMinimumValueKey as String] as? NSNumber,
               let maximum = axis[kCTFontVariationAxisMaximumValueKey as String] as? NSNumber {
                var variations = (CTFontCopyVariation(custom) as? [NSNumber: NSNumber]) ?? [:]
                let roundedWeight = (weightValue / 100).rounded() * 100
                variations[NSNumber(value: 0x77676874)] = NSNumber(value: min(maximum.doubleValue, max(minimum.doubleValue, roundedWeight)))
                descriptor = descriptor.addingAttributes([
                    UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variations,
                ])
            }
            base = UIFont(descriptor: descriptor, size: size)
        } else {
            base = UIFont.systemFont(ofSize: size, weight: weight)
        }
        return scaled ? UIFontMetrics(forTextStyle: role.textStyle).scaledFont(for: base, compatibleWith: traits) : base
    }

    public func lineHeight(_ role: SXXWTextRole) -> CGFloat {
        CGFloat(try! scalar("typography.\(role.rawValue).lineHeight"))
    }

    public func attributedString(_ string: String, role: SXXWTextRole = .bodyMedium,
                                 color token: SXXWColorToken = .contentPrimary) -> NSAttributedString {
        let resolvedFont = font(role)
        let paragraph = NSMutableParagraphStyle()
        let height = resolvedFont.pointSize * lineHeight(role)
        paragraph.minimumLineHeight = height
        paragraph.maximumLineHeight = height
        return NSAttributedString(string: string, attributes: [
            .font: resolvedFont, .foregroundColor: color(token), .paragraphStyle: paragraph,
        ])
    }

    private func resolve(_ expression: String) -> SXXWColor {
        let parts = expression.split(separator: "@", maxSplits: 1).map(String.init)
        let base: SXXWColor
        if let token = SXXWColorToken(rawValue: parts[0]) { base = rgba(token) }
        else { base = try! SXXWColor(hex: parts[0]) }
        if parts.count == 2 { return try! base.withAlpha(Double(parts[1])!) }
        return base
    }
}

public extension UIColor {
    convenience init(_ value: SXXWColor) {
        self.init(red: CGFloat(value.red), green: CGFloat(value.green), blue: CGFloat(value.blue), alpha: CGFloat(value.alpha))
    }
}

/// UIKit is the one theme resolver. SwiftUI adapters call this object too.
public final class SXXWUIKitTheme: ObservableObject {
    public let objectWillChange = ObservableObjectPublisher()
    public let controller: SXXWThemeController
    private var observation: SXXWThemeObservation?

    @MainActor public init(controller: SXXWThemeController) {
        self.controller = controller
        observation = try? controller.observe(deliverCurrent: false) { [weak self] _ in self?.objectWillChange.send() }
    }

    @MainActor public convenience init(configuration: SXXWThemeConfiguration = .init(), storage: SXXWThemeStorage? = nil) {
        self.init(controller: SXXWThemeController(initial: configuration, storage: storage))
    }

    @MainActor public func resolve(for traits: UITraitCollection) -> SXXWResolvedTheme {
        SXXWResolvedTheme(configuration: controller.configuration, traits: traits, local: .empty)
    }

    /// Local composition is validated against inherited values, including breakpoint ordering.
    @MainActor public func resolve(for traits: UITraitCollection, local: SXXWThemeOverrides) throws -> SXXWResolvedTheme {
        let configuration = controller.configuration
        _ = try configuration.light.merging(local)
        _ = try configuration.dark.merging(local)
        return SXXWResolvedTheme(configuration: configuration, traits: traits, local: local)
    }

    @MainActor public var preferredUserInterfaceStyle: UIUserInterfaceStyle {
        switch controller.configuration.mode {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }

    /// Dynamic color uses the querying view's traits, never a global current trait collection.
    @MainActor public func dynamicColor(_ token: SXXWColorToken) -> UIColor {
        let configuration = controller.configuration
        return UIColor { traits in SXXWResolvedTheme(configuration: configuration, traits: traits, local: .empty).color(token) }
    }

    /// Component equivalent of dynamicColor(_:), resolved using the native control's own traits.
    @MainActor public func dynamicComponentColor(_ token: SXXWComponentColorToken) -> UIColor {
        let configuration = controller.configuration
        return UIColor { traits in SXXWResolvedTheme(configuration: configuration, traits: traits, local: .empty).componentColor(token) }
    }
}
#endif
