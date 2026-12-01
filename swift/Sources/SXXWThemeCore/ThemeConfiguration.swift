import Foundation

public enum SXXWThemeMode: String, CaseIterable, Codable, Sendable {
    case system, light, dark
}

public enum SXXWThemeAppearance: String, Codable, Sendable {
    case light, dark
}

public enum SXXWThemeError: Error, Equatable, LocalizedError {
    case invalidColor
    case invalidScalar(String)
    case unknownToken(String)
    case unsupportedVersion(Int)
    case disposed

    public var errorDescription: String? {
        switch self {
        case .invalidColor: return "An sRGB color requires finite channels in 0...1."
        case .invalidScalar(let key): return "Invalid theme scalar: \(key)."
        case .unknownToken(let key): return "Unknown theme token: \(key)."
        case .unsupportedVersion(let version): return "Unsupported theme preferences version: \(version)."
        case .disposed: return "The theme controller has been disposed."
        }
    }
}

/// Unpremultiplied sRGB channels and alpha, each in 0...1. No alpha quantization.
public struct SXXWColor: Equatable, Codable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double
    public let alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) throws {
        guard [red, green, blue, alpha].allSatisfy({ $0.isFinite && (0...1).contains($0) }) else {
            throw SXXWThemeError.invalidColor
        }
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public init(hex: String) throws {
        let text = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard (text.count == 6 || text.count == 8),
              text.unicodeScalars.allSatisfy({ CharacterSet(charactersIn: "0123456789abcdefABCDEF").contains($0) }),
              let raw = UInt32(text, radix: 16) else { throw SXXWThemeError.invalidColor }
        let rgba = text.count == 6 ? (UInt64(raw) << 8) | 255 : UInt64(raw)
        try self.init(red: Double((rgba >> 24) & 255) / 255,
                      green: Double((rgba >> 16) & 255) / 255,
                      blue: Double((rgba >> 8) & 255) / 255,
                      alpha: Double(rgba & 255) / 255)
    }

    public func withAlpha(_ value: Double) throws -> Self {
        try Self(red: red, green: green, blue: blue, alpha: value)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(red: c.decode(Double.self, forKey: .red),
                      green: c.decode(Double.self, forKey: .green),
                      blue: c.decode(Double.self, forKey: .blue),
                      alpha: c.decode(Double.self, forKey: .alpha))
    }
}

/// An immutable set of overrides. An absent entry inherits the standard token.
public struct SXXWThemeOverrides: Equatable, Codable, Sendable {
    public let colors: [String: SXXWColor]
    public let componentColors: [String: SXXWColor]
    public let semanticColors: [String: SXXWColor]
    public let scalars: [String: Double]

    public init(colors: [String: SXXWColor] = [:], componentColors: [String: SXXWColor] = [:],
                semanticColors: [String: SXXWColor] = [:], scalars: [String: Double] = [:]) throws {
        for key in colors.keys where SXXWColorToken(rawValue: key) == nil { throw SXXWThemeError.unknownToken(key) }
        for key in componentColors.keys where SXXWComponentColorToken(rawValue: key) == nil { throw SXXWThemeError.unknownToken(key) }
        let semanticKeys = Set(SXXWTokenData.lightSemanticColors.keys).union(SXXWTokenData.darkSemanticColors.keys)
        for key in semanticColors.keys where !semanticKeys.contains(key) { throw SXXWThemeError.unknownToken(key) }
        for (key, value) in scalars {
            guard SXXWTokenData.scalars[key] != nil else { throw SXXWThemeError.unknownToken(key) }
            let isCurveY = key.hasPrefix("motion.curve.") && (key.hasSuffix(".y1") || key.hasSuffix(".y2"))
            let requiresPositive = key.hasPrefix("font.") || key.hasPrefix("typography.") || key.hasPrefix("breakpoint.") || key.hasPrefix("control.")
            let isCurveX = key.hasPrefix("motion.curve.") && (key.hasSuffix(".x1") || key.hasSuffix(".x2"))
            let isWeight = key.hasPrefix("font.weight.") || key.hasSuffix(".weight")
            guard value.isFinite, (isCurveY || value >= 0),
                  (!requiresPositive || value > 0), (!isCurveX || value <= 1),
                  (!isWeight || (100...900).contains(value)),
                  (key != "radius.circle" || value <= 0.5) else {
                throw SXXWThemeError.invalidScalar(key)
            }
        }
        let mobile = scalars["breakpoint.mobile"] ?? SXXWTokenData.scalars["breakpoint.mobile"]!
        let tablet = scalars["breakpoint.tablet"] ?? SXXWTokenData.scalars["breakpoint.tablet"]!
        let desktop = scalars["breakpoint.desktop"] ?? SXXWTokenData.scalars["breakpoint.desktop"]!
        guard mobile < tablet, tablet < desktop else { throw SXXWThemeError.invalidScalar("breakpoint order") }
        self.colors = colors
        self.componentColors = componentColors
        self.semanticColors = semanticColors
        self.scalars = scalars
    }

    public static let empty = try! SXXWThemeOverrides()

    public func withColor(_ token: SXXWColorToken, _ color: SXXWColor?) throws -> Self {
        var values = colors
        values[token.rawValue] = color
        return try Self(colors: values, componentColors: componentColors, semanticColors: semanticColors, scalars: scalars)
    }

    public func withComponentColor(_ token: SXXWComponentColorToken, _ color: SXXWColor?) throws -> Self {
        var values = componentColors
        values[token.rawValue] = color
        return try Self(colors: colors, componentColors: values, semanticColors: semanticColors, scalars: scalars)
    }

    public func withSemanticColor(_ key: String, _ color: SXXWColor?) throws -> Self {
        guard SXXWTokenData.lightSemanticColors[key] != nil || SXXWTokenData.darkSemanticColors[key] != nil else {
            throw SXXWThemeError.unknownToken(key)
        }
        var values = semanticColors
        values[key] = color
        return try Self(colors: colors, componentColors: componentColors, semanticColors: values, scalars: scalars)
    }

    public func withScalar(_ key: String, _ value: Double?) throws -> Self {
        guard SXXWTokenData.scalars[key] != nil else { throw SXXWThemeError.unknownToken(key) }
        var values = scalars
        values[key] = value
        return try Self(colors: colors, componentColors: componentColors, semanticColors: semanticColors, scalars: values)
    }

    /// Entries in `local` replace matching parent entries. Neither input mutates.
    public func merging(_ local: Self) throws -> Self {
        try Self(colors: colors.merging(local.colors) { _, b in b },
                 componentColors: componentColors.merging(local.componentColors) { _, b in b },
                 semanticColors: semanticColors.merging(local.semanticColors) { _, b in b },
                 scalars: scalars.merging(local.scalars) { _, b in b })
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(colors: c.decode([String: SXXWColor].self, forKey: .colors),
                      componentColors: c.decode([String: SXXWColor].self, forKey: .componentColors),
                      semanticColors: c.decode([String: SXXWColor].self, forKey: .semanticColors),
                      scalars: c.decode([String: Double].self, forKey: .scalars))
    }
}

public struct SXXWThemeConfiguration: Equatable, Codable, Sendable {
    public let mode: SXXWThemeMode
    public let light: SXXWThemeOverrides
    public let dark: SXXWThemeOverrides
    public let fontFamily: String?

    public init(mode: SXXWThemeMode = .system, light: SXXWThemeOverrides = .empty,
                dark: SXXWThemeOverrides = .empty, fontFamily: String? = nil) {
        self.mode = mode
        self.light = light
        self.dark = dark
        self.fontFamily = fontFamily
    }

    public func withMode(_ value: SXXWThemeMode) -> Self {
        Self(mode: value, light: light, dark: dark, fontFamily: fontFamily)
    }

    public func withOverrides(_ value: SXXWThemeOverrides, for appearance: SXXWThemeAppearance) -> Self {
        Self(mode: mode, light: appearance == .light ? value : light,
             dark: appearance == .dark ? value : dark, fontFamily: fontFamily)
    }

    public func overrides(for appearance: SXXWThemeAppearance) -> SXXWThemeOverrides {
        appearance == .dark ? dark : light
    }

    public func appearance(system: SXXWThemeAppearance) -> SXXWThemeAppearance {
        switch mode {
        case .system: return system
        case .light: return .light
        case .dark: return .dark
        }
    }
}
