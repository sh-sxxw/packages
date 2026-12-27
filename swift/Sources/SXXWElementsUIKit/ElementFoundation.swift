#if canImport(UIKit)
import UIKit
@_exported import SXXWThemeUIKit

public enum SXXWElementError: Error, Equatable { case duplicateOption, emptyAccessibleName }
public enum SXXWElementSize: CGFloat, CaseIterable { case extraSmall = 28, small = 32, medium = 36, large = 40, extraLarge = 48 }
public enum SXXWButtonVariant { case filled, tonal, outlined, text }
public enum SXXWSegmentedVariant { case brand, neutral, ghost }
public struct SXXWElementOption<Value: Hashable> {
    public let value: Value
    public let title: String
    public let image: UIImage?
    public let isEnabled: Bool
    public init(_ value: Value, title: String, image: UIImage? = nil, isEnabled: Bool = true) {
        self.value = value; self.title = title; self.image = image; self.isEnabled = isEnabled
    }
}

@MainActor
open class SXXWElementView: UIView, SXXWMotionPreferenceProviding {
    /// Host opt-in; false inherits the system preference and ancestor scopes.
    public var prefersReducedMotion = false { didSet { if prefersReducedMotion != oldValue { sxxwNotifyMotionPreference(in: self) } } }
    internal func notifyMotionPreference() { storedMotion?.ownerPreferenceChanged(); motionPreferenceDidChange() }
    internal func motionPreferenceDidChange() {}
    private let binding: SXXWThemeBinding
    public var theme: SXXWUIKitTheme { binding.theme }
    private var storedMotion: SXXWElementMotion?
    internal var elementMotion: SXXWElementMotion { if let storedMotion { return storedMotion }; let value = SXXWElementMotion(owner: self); storedMotion = value; return value }
    public init(theme: SXXWUIKitTheme) {
        binding = SXXWThemeBinding(theme)
        super.init(frame: .zero)
        configureElement()
    }

    public init(theme: SXXWUIKitTheme? = nil) {
        binding = SXXWThemeBinding(theme)
        super.init(frame: .zero)
        configureElement()
    }

    internal init(theme: SXXWUIKitTheme?, fallback: @escaping @MainActor () -> SXXWUIKitTheme) {
        binding = SXXWThemeBinding(theme, makeDefault: fallback)
        super.init(frame: .zero)
        configureElement()
    }

    private func configureElement() {
        setContentHuggingPriority(.required, for: .vertical)
        binding.attach(to: self) { [weak self] in self?.refreshTheme() }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init(theme:)") }
    public func setTheme(_ value: SXXWUIKitTheme) { binding.setOverride(value, refreshIfUnchanged: true) }
    public func inheritTheme() { binding.setOverride(nil) }
    // Older UIKit versions have no custom trait notifications for a moved ancestor.
    open override func layoutSubviews() {
        if #unavailable(iOS 17.0) { binding.updateSource() }
        super.layoutSubviews()
    }
    open override func didMoveToSuperview() {
        super.didMoveToSuperview()
        binding.updateSource()
    }
    public func refreshTheme() {
        let style = theme.preferredUserInterfaceStyle
        if overrideUserInterfaceStyle != style { overrideUserInterfaceStyle = style }
        applyTheme(theme.resolve(for: traitCollection))
    }
    open func applyTheme(_ resolved: SXXWResolvedTheme) {}
    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection); refreshTheme()
    }
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        if !binding.updateSource() { refreshTheme() }
        storedMotion?.windowChanged()
    }
}

@MainActor
open class SXXWElementControl: UIControl, SXXWMotionPreferenceProviding {
    /// Host opt-in; false inherits the system preference and ancestor scopes.
    public var prefersReducedMotion = false { didSet { if prefersReducedMotion != oldValue { sxxwNotifyMotionPreference(in: self) } } }
    internal func notifyMotionPreference() { storedMotion?.ownerPreferenceChanged(); motionPreferenceDidChange() }
    internal func motionPreferenceDidChange() {}
    private let binding: SXXWThemeBinding
    public var theme: SXXWUIKitTheme { binding.theme }
    public private(set) var isHovered = false
    private var storedMotion: SXXWElementMotion?
    internal var elementMotion: SXXWElementMotion { if let storedMotion { return storedMotion }; let value = SXXWElementMotion(owner: self); storedMotion = value; return value }
    public override var isEnabled: Bool { didSet { refreshTheme() } }
    public override var isHighlighted: Bool { didSet { refreshTheme() } }
    public init(theme: SXXWUIKitTheme) {
        binding = SXXWThemeBinding(theme)
        super.init(frame: .zero)
        configureElement()
    }

    public init(theme: SXXWUIKitTheme? = nil) {
        binding = SXXWThemeBinding(theme)
        super.init(frame: .zero)
        configureElement()
    }

    private func configureElement() {
        setContentHuggingPriority(.required, for: .vertical)
        isAccessibilityElement = true
        addTarget(self, action: #selector(touchActivated), for: .touchUpInside)
        addGestureRecognizer(UIHoverGestureRecognizer(target: self, action: #selector(hoverChanged(_:))))
        binding.attach(to: self) { [weak self] in self?.refreshTheme() }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init(theme:)") }
    public func setTheme(_ value: SXXWUIKitTheme) { binding.setOverride(value, refreshIfUnchanged: true) }
    public func inheritTheme() { binding.setOverride(nil) }
    // Older UIKit versions have no custom trait notifications for a moved ancestor.
    open override func layoutSubviews() {
        if #unavailable(iOS 17.0) { binding.updateSource() }
        super.layoutSubviews()
    }
    open override func didMoveToSuperview() {
        super.didMoveToSuperview()
        binding.updateSource()
    }
    public func refreshTheme() {
        let style = theme.preferredUserInterfaceStyle
        if overrideUserInterfaceStyle != style { overrideUserInterfaceStyle = style }
        applyTheme(theme.resolve(for: traitCollection))
        if isInteractionAvailable { accessibilityTraits.remove(.notEnabled) } else { accessibilityTraits.insert(.notEnabled) }
    }
    open func applyTheme(_ resolved: SXXWResolvedTheme) {}
    /// A user intent only. Controlled subclasses do not commit a new value here.
    open var isInteractionAvailable: Bool { isEnabled }
    open func activate() {}
    @objc private func touchActivated() { if isInteractionAvailable { activate() } }
    @objc private func hoverChanged(_ recognizer: UIHoverGestureRecognizer) {
        isHovered = isEnabled && (recognizer.state == .began || recognizer.state == .changed); refreshTheme()
    }
    open override var canBecomeFocused: Bool { isInteractionAvailable }
    open override func accessibilityActivate() -> Bool { guard isInteractionAvailable else { return false }; activate(); return true }
    open override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if #available(iOS 13.4, *), presses.contains(where: { $0.key?.keyCode == .keyboardSpacebar || $0.key?.keyCode == .keyboardReturnOrEnter }) {
            if isInteractionAvailable { activate() }; return
        }
        super.pressesEnded(presses, with: event)
    }
    open override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
        super.didUpdateFocus(in: context, with: coordinator); refreshTheme()
    }
    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection); refreshTheme()
    }
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        if !binding.updateSource() { refreshTheme() }
        storedMotion?.windowChanged()
    }
}

@MainActor
internal func pin(_ child: UIView, in parent: UIView, insets: NSDirectionalEdgeInsets = .zero) {
    child.translatesAutoresizingMaskIntoConstraints = false
    parent.addSubview(child)
    NSLayoutConstraint.activate([
        child.leadingAnchor.constraint(equalTo: parent.leadingAnchor, constant: insets.leading),
        child.trailingAnchor.constraint(equalTo: parent.trailingAnchor, constant: -insets.trailing),
        child.topAnchor.constraint(equalTo: parent.topAnchor, constant: insets.top),
        child.bottomAnchor.constraint(equalTo: parent.bottomAnchor, constant: -insets.bottom)
    ])
}
#endif
