#if canImport(UIKit)
import UIKit

/// Subclass to theme native system controls. This is a scope host, not an elements library.
@MainActor
open class SXXWThemeViewController: UIViewController {
    public private(set) var theme: SXXWUIKitTheme
    public private(set) var localOverrides: SXXWThemeOverrides = .empty
    public private(set) var lastResolutionError: Error?
    private var observation: SXXWThemeObservation?

    public init(theme: SXXWUIKitTheme) {
        self.theme = theme
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("Use init(theme:)") }

    public func setLocalOverrides(_ value: SXXWThemeOverrides) throws {
        _ = try theme.resolve(for: traitCollection, local: value)
        localOverrides = value
        if isViewLoaded { refreshTheme() }
    }

    /// Rebinds a host to another explicit scope without recreating native controls.
    public func setTheme(_ value: SXXWUIKitTheme) {
        guard theme !== value else { return }
        stopObservingTheme()
        theme = value
        if isViewLoaded {
            startObservingTheme()
            refreshTheme()
        }
    }

    open override func viewDidLoad() {
        super.viewDidLoad()
        startObservingTheme()
        refreshTheme()
    }

    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        refreshTheme()
    }

    public final func refreshTheme() {
        guard isViewLoaded else { return }
        let preferred = theme.preferredUserInterfaceStyle
        if overrideUserInterfaceStyle != preferred { overrideUserInterfaceStyle = preferred }
        do {
            let resolved = try theme.resolve(for: traitCollection, local: localOverrides)
            lastResolutionError = nil
            applyTheme(resolved)
        } catch {
            // Preserve the last valid UI; the host can inspect the invalid composition.
            lastResolutionError = error
        }
    }

    /// Updates styles only; subclasses preserve their existing controls and user state.
    open func applyTheme(_ resolved: SXXWResolvedTheme) {
        view.backgroundColor = resolved.color(.backgroundPage)
        view.tintColor = resolved.color(.brandDefault)
    }

    /// Detach this host without disposing a controller shared by other hosts.
    public func stopObservingTheme() { observation?.cancel(); observation = nil }

    private func startObservingTheme() {
        observation = try? theme.controller.observe(deliverCurrent: false) { [weak self] _ in self?.refreshTheme() }
    }
}
#endif
