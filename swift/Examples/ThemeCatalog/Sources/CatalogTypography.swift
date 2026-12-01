import UIKit
import CoreText
import SXXWThemeUIKit

/// Font ownership belongs to this example host; the SDK keeps its system default.
@MainActor
enum CatalogTypography {
    static let fallbackPostScriptName = "NotoSansSC-Thin"
    static let chineseSample = "标准主题清晰，一以贯之。切换外观，内容和编辑状态保持不变。所有控件均为系统控件，用于演示主题。系统亮色暗色当前：在这里输入，切换主题后仍会保留主题预览输入预览比例预览开关恢复默认返回SwiftUI封装"

    static let selectedFontFamily: String? = {
        let systemWorks = [UIFont.Weight.regular, .medium].allSatisfy {
            canRender(chineseSample, font: .systemFont(ofSize: 16, weight: $0), usingSystemFallback: true)
        }
        if systemWorks { return nil }
        guard let font = UIFont(name: fallbackPostScriptName, size: 16),
              canRender(chineseSample, font: font) else {
            preconditionFailure("The catalog's bundled Noto Sans SC font could not be loaded")
        }
        return fallbackPostScriptName
    }()

    static func configuration(_ value: SXXWThemeConfiguration = .init()) -> SXXWThemeConfiguration {
        .init(mode: value.mode, light: value.light, dark: value.dark, fontFamily: selectedFontFamily)
    }

    static func logSelection(for theme: SXXWUIKitTheme, traits: UITraitCollection) {
        #if DEBUG
        let resolved = theme.resolve(for: traits)
        print("CATALOG_FONT_SELECTION family=\(resolved.configuration.fontFamily ?? "system")")
        for role in [SXXWTextRole.bodyLarge, .headlineMedium] {
            let font = resolved.font(role, scaled: false)
            print("CATALOG_FONT_ACTUAL role=\(role.rawValue) name=\(font.fontName) variation=\(String(describing: CTFontCopyVariation(font))) traits=\(CTFontCopyTraits(font))")
        }
        #endif
    }

    static func canRender(_ text: String, font: UIFont, usingSystemFallback: Bool = false) -> Bool {
        for character in text {
            let string = String(character)
            let characters = Array(string.utf16)
            let candidate: CTFont = usingSystemFallback
                ? CTFontCreateForString(font, string as CFString, CFRange(location: 0, length: characters.count))
                : font
            var glyphs = [CGGlyph](repeating: 0, count: characters.count)
            guard CTFontGetGlyphsForCharacters(candidate, characters, &glyphs, characters.count),
                  !glyphs.contains(0), !String(CTFontCopyPostScriptName(candidate)).contains("LastResort") else { return false }
        }
        return true
    }
}

/// Applies the host's font policy to older saved preferences before the SDK restores them.
@MainActor
final class CatalogPreferenceStorage: SXXWThemeStorage {
    let key: String
    private let defaults: UserDefaults

    init(key: String, defaults: UserDefaults = .standard) {
        self.key = key
        self.defaults = defaults
    }

    func load() async throws -> Data? {
        guard let data = defaults.data(forKey: key) else { return nil }
        let saved = try JSONDecoder().decode(Preferences.self, from: data)
        guard saved.version == 1 else { return data }
        return try JSONEncoder().encode(Preferences(version: saved.version,
                                                   configuration: CatalogTypography.configuration(saved.configuration)))
    }

    func save(_ data: Data) async throws { defaults.set(data, forKey: key) }

    private struct Preferences: Codable {
        let version: Int
        let configuration: SXXWThemeConfiguration
    }
}
