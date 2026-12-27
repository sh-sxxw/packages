#if canImport(UIKit)
import UIKit

/// Subclass to theme native controls. An omitted theme follows the enclosing scope.
@MainActor
open class SXXWThemeViewController: UIViewController {
    private let binding: SXXWThemeBinding
    public var theme: SXXWUIKitTheme { binding.theme }
    public private(set) var localOverrides: SXXWThemeOverrides = .empty
    public private(set) var lastResolutionError: Error?

    /// Keep the original designated initializer available to existing subclasses.
    public init(theme: SXXWUIKitTheme) {
        binding = SXXWThemeBinding(theme)
        super.init(nibName: nil, bundle: nil)
    }

    public init(theme: SXXWUIKitTheme? = nil) {
        binding = SXXWThemeBinding(theme)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("Use init(theme:)") }

    public func setLocalOverrides(_ value: SXXWThemeOverrides) throws {
        _ = try theme.resolve(for: traitCollection, local: value)
        localOverrides = value
        if isViewLoaded { refreshTheme() }
    }

    public func setTheme(_ value: SXXWUIKitTheme) { binding.setOverride(value) }
    public func inheritTheme() { binding.setOverride(nil) }

    /// Anchored surfaces may be presented outside the anchor's view hierarchy.
    package weak var themeAnchor: UIView? {
        didSet { if isViewLoaded { binding.updateSource() } }
    }

    private func externalSource() -> UIView? {
        if let themeAnchor { return themeAnchor }
        if parent == nil, let presenter = presentingViewController { return presenter.viewIfLoaded }
        return viewIfLoaded?.superview == nil ? parent?.viewIfLoaded : nil
    }

    open override func viewDidLoad() {
        super.viewDidLoad()
        binding.attach(to: view, externalSource: { [weak self] in self?.externalSource() }) { [weak self] in
            self?.refreshTheme()
        }
        refreshTheme()
    }

    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        binding.updateSource()
    }

    open override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        binding.updateSource()
    }

    open override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        if isViewLoaded { binding.updateSource() }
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
            lastResolutionError = error
        }
    }

    /// Updates styles only; subclasses preserve their existing controls and user state.
    open func applyTheme(_ resolved: SXXWResolvedTheme) {
        view.backgroundColor = resolved.color(.backgroundPage)
        view.tintColor = resolved.color(.brandDefault)
    }

    /// Detach this host without disposing a controller shared by other hosts.
    public func stopObservingTheme() { binding.stop() }
}
#endif
