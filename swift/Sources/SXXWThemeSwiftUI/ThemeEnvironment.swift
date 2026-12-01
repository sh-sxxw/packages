#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
@_exported import SXXWThemeUIKit

private struct SXXWThemeEnvironmentKey: EnvironmentKey {
    static let defaultValue: SXXWUIKitTheme? = nil
}

public extension EnvironmentValues {
    /// Explicitly injected scope; nil means the host has not installed a theme.
    var sxxwTheme: SXXWUIKitTheme? {
        get { self[SXXWThemeEnvironmentKey.self] }
        set { self[SXXWThemeEnvironmentKey.self] = newValue }
    }
}

/// Installs one existing UIKit theme instance. It neither creates nor owns the controller.
public struct SXXWThemeScope<Content: View>: View {
    @ObservedObject private var theme: SXXWUIKitTheme
    private let content: Content

    @MainActor
    public init(theme: SXXWUIKitTheme, @ViewBuilder content: () -> Content) {
        self.theme = theme
        self.content = content()
    }

    /// Consumers using @EnvironmentObject receive configuration updates from the same instance.
    public var body: some View { content.environment(\.sxxwTheme, theme).environmentObject(theme) }
}

/// Bridges a UIKit theme host into SwiftUI. UIKit retains the one resolution path.
/// Build once per stable SwiftUI identity; update must preserve native editing state.
public struct SXXWThemedController<Controller: SXXWThemeViewController>: UIViewControllerRepresentable {
    public typealias UIViewControllerType = Controller
    @ObservedObject private var theme: SXXWUIKitTheme
    private let make: (SXXWUIKitTheme) -> Controller
    private let update: (Controller) -> Void

    public init(theme: SXXWUIKitTheme, make: @escaping (SXXWUIKitTheme) -> Controller,
                update: @escaping (Controller) -> Void = { _ in }) {
        self.theme = theme
        self.make = make
        self.update = update
    }

    public func makeUIViewController(context: Context) -> Controller { make(theme) }

    public func updateUIViewController(_ controller: Controller, context: Context) {
        controller.setTheme(theme)
        update(controller)
        controller.refreshTheme()
    }

    public static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.stopObservingTheme()
    }
}
#endif
