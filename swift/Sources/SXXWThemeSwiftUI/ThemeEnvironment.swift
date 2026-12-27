#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import Combine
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

/// Resolve after SwiftUI has installed the environment. A local override never
/// replaces the inherited value, so removing it immediately reveals the latest scope.
@propertyWrapper
package struct SXXWThemeSource: DynamicProperty {
    private let explicit: SXXWUIKitTheme?
    @Environment(\.sxxwTheme) private var inherited
    @State private var fallback = Fallback()
    @ObservedObject private var changes = Changes()

    package init(_ explicit: SXXWUIKitTheme?) { self.explicit = explicit }

    @MainActor package var wrappedValue: SXXWUIKitTheme {
        let theme = explicit ?? inherited ?? fallback.theme
        changes.observe(theme)
        return theme
    }

    /// Keep an isolated fallback across updates on iOS 13 without eagerly making
    /// a controller for every view that already has a scope.
    private final class Fallback {
        @MainActor lazy var theme = SXXWUIKitTheme()
    }

    /// UIKit observes its own theme. SwiftUI must also refresh representable
    /// update closures when the same controller changes its configuration.
    private final class Changes: ObservableObject {
        let objectWillChange = ObservableObjectPublisher()
        private weak var current: SXXWUIKitTheme?
        private var subscription: AnyCancellable?

        func observe(_ theme: SXXWUIKitTheme) {
            guard current !== theme else { return }
            current = theme
            subscription = theme.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }
        }
    }
}

/// Installs the same theme for both SwiftUI environment access paths.
public struct SXXWThemeScope<Content: View>: View {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    private let content: Content

    @MainActor
    public init(theme: SXXWUIKitTheme? = nil, @ViewBuilder content: () -> Content) {
        self._theme = SXXWThemeSource(theme)
        self.content = content()
    }

    /// Consumers using @EnvironmentObject receive configuration updates from the same instance.
    public var body: some View {
        let active = theme
        return content.environment(\.sxxwTheme, active).environmentObject(active)
    }
}

/// Bridges a UIKit theme host into SwiftUI. UIKit retains the one resolution path.
/// Build once per stable SwiftUI identity; update must preserve native editing state.
public struct SXXWThemedController<Controller: SXXWThemeViewController>: UIViewControllerRepresentable {
    public typealias UIViewControllerType = Controller
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    private let make: (SXXWUIKitTheme) -> Controller
    private let update: (Controller) -> Void

    public init(theme: SXXWUIKitTheme? = nil, make: @escaping () -> Controller,
                update: @escaping (Controller) -> Void = { _ in }) {
        self.init(theme: theme, make: { _ in make() }, update: update)
    }

    public init(theme: SXXWUIKitTheme? = nil, make: @escaping (SXXWUIKitTheme) -> Controller,
                update: @escaping (Controller) -> Void = { _ in }) {
        self._theme = SXXWThemeSource(theme)
        self.make = make
        self.update = update
    }

    public func makeUIViewController(context: Context) -> Controller {
        let active = theme
        let controller = make(active)
        if controller.theme !== active { controller.setTheme(active) }
        return controller
    }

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
