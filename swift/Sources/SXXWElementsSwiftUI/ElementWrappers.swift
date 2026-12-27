#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
@_exported import SXXWElementsUIKit
@_exported import SXXWThemeSwiftUI

/// Proposals constrain width; intrinsic controls keep their fitting height instead of
/// accepting an arbitrarily tall measurement proposal from a hosting container.
@available(iOS 16.0, *)
@MainActor
internal func sxxwElementFittingSize(_ view: UIView, proposal: ProposedViewSize) -> CGSize {
    let width = proposal.width ?? max(0, view.intrinsicContentSize.width)
    let fit = view.systemLayoutSizeFitting(CGSize(width: width, height: 0), withHorizontalFittingPriority: proposal.width == nil ? .fittingSizeLevel : .required, verticalFittingPriority: .fittingSizeLevel)
    if view is SXXWOverlay || view is SXXWLayers || (view as? SXXWDivider)?.axis == .vertical {
        return CGSize(width: proposal.width ?? fit.width, height: proposal.height ?? max(0, fit.height))
    }
    return CGSize(width: proposal.width ?? max(0, fit.width), height: max(0, fit.height))
}

/// Wraps an existing UIKit element without another renderer or a second theme resolver.
public struct SXXWUIKitElement<Native: SXXWElementView>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    private let make: (SXXWUIKitTheme) -> Native
    private let update: (Native) -> Void
    public init(theme: SXXWUIKitTheme? = nil, make: @escaping () -> Native,
                update: @escaping (Native) -> Void = { _ in }) {
        self.init(theme: theme, make: { _ in make() }, update: update)
    }

    public init(theme: SXXWUIKitTheme? = nil, make: @escaping (SXXWUIKitTheme) -> Native, update: @escaping (Native) -> Void = { _ in }) {
        self._theme = SXXWThemeSource(theme); self.make = make; self.update = update
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: Native, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> Native {
        let active = theme
        let view = make(active)
        if view.theme !== active { view.setTheme(active) }
        return view
    }
    public func updateUIView(_ view: Native, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; update(view) }
}

public struct SXXWButtonView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    public var title: String
    public var variant: SXXWButtonVariant
    public var size: SXXWElementSize?
    public var isLoading: Bool
    public var action: () -> Void
    public var style: ((SXXWButton, SXXWResolvedTheme) -> Void)?
    public init(_ title: String, variant: SXXWButtonVariant = .filled, size: SXXWElementSize? = nil, isLoading: Bool = false,
                theme: SXXWUIKitTheme? = nil, style: ((SXXWButton, SXXWResolvedTheme) -> Void)? = nil, action: @escaping () -> Void) {
        self.style = style; self.title = title; self.variant = variant; self.size = size; self.isLoading = isLoading; self._theme = SXXWThemeSource(theme); self.action = action
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWButton, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWButton { SXXWButton(title, variant: variant, size: size, theme: theme) }
    public func updateUIView(_ view: SXXWButton, context: Context) {
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.title = title; view.variant = variant; view.size = size; view.isLoading = isLoading; view.isEnabled = isEnabled
        view.onPress = action; view.configureStyle = style
    }
    public static func dismantleUIView(_ view: SXXWButton, coordinator: ()) { view.onPress = nil }
}

public struct SXXWIconButtonView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    public var image: UIImage
    public var accessibleName: String
    public var action: () -> Void
    public init(image: UIImage, accessibleName: String, theme: SXXWUIKitTheme? = nil, action: @escaping () -> Void) {
        precondition(!accessibleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        self.image = image; self.accessibleName = accessibleName; self._theme = SXXWThemeSource(theme); self.action = action
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWIconButton, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWIconButton { try! SXXWIconButton(image: image, accessibleName: accessibleName, theme: theme) }
    public func updateUIView(_ view: SXXWIconButton, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.image = image; view.accessibilityLabel = accessibleName; view.isEnabled = isEnabled; view.onPress = action }
    public static func dismantleUIView(_ view: SXXWIconButton, coordinator: ()) { view.onPress = nil }
}

public struct SXXWInputView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    @Binding public var text: String
    public var label: String?
    public var placeholder: String?
    public var hint: String?
    public var error: String?
    public var isReadOnly: Bool
    public var clearAccessibleName: String
    public var onSubmit: ((String) -> Void)?
    public var style: ((SXXWInput, SXXWResolvedTheme) -> Void)?
    public init(text: Binding<String>, label: String? = nil, placeholder: String? = nil, hint: String? = nil,
                error: String? = nil, isReadOnly: Bool = false, clearAccessibleName: String = "Clear", theme: SXXWUIKitTheme? = nil, style: ((SXXWInput, SXXWResolvedTheme) -> Void)? = nil, onSubmit: ((String) -> Void)? = nil) {
        self.style = style; _text = text; self.label = label; self.placeholder = placeholder; self.hint = hint; self.error = error; self.isReadOnly = isReadOnly; self.clearAccessibleName = clearAccessibleName; self._theme = SXXWThemeSource(theme); self.onSubmit = onSubmit
    }
    public final class Coordinator { var parent: SXXWInputView; init(_ parent: SXXWInputView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWInput, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWInput { SXXWInput(text: text, label: label, placeholder: placeholder, theme: theme) }
    public func updateUIView(_ view: SXXWInput, context: Context) {
        context.coordinator.parent = self
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.label = label; view.placeholder = placeholder; view.hint = hint; view.error = error
        view.isEnabled = isEnabled; view.isReadOnly = isReadOnly; view.showsClearButton = true; view.clearAccessibleName = clearAccessibleName
        view.setText(text); view.configureStyle = style
        let coordinator = context.coordinator
        view.onTextChanged = { [weak coordinator] in coordinator?.parent.text = $0 }
        view.onSubmit = { [weak coordinator] in coordinator?.parent.onSubmit?($0) }
    }
    public static func dismantleUIView(_ view: SXXWInput, coordinator: Coordinator) { view.onTextChanged = nil; view.onSubmit = nil; view.onClear = nil }
}

public struct SXXWSearchInputView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    @Binding public var text: String
    public var placeholder: String?
    public var accessibleName: String
    public var onSubmit: ((String) -> Void)?
    public init(text: Binding<String>, placeholder: String? = nil, accessibleName: String, theme: SXXWUIKitTheme? = nil, onSubmit: ((String) -> Void)? = nil) {
        _text = text; self.placeholder = placeholder; self.accessibleName = accessibleName; self._theme = SXXWThemeSource(theme); self.onSubmit = onSubmit
    }
    public final class Coordinator { var parent: SXXWSearchInputView; init(_ parent: SXXWSearchInputView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWSearchInput, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWSearchInput { SXXWSearchInput(text: text, placeholder: placeholder, theme: theme) }
    public func updateUIView(_ view: SXXWSearchInput, context: Context) {
        context.coordinator.parent = self
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.placeholder = placeholder; view.isEnabled = isEnabled; view.textField.accessibilityLabel = accessibleName; view.setText(text)
        let coordinator = context.coordinator
        view.onTextChanged = { [weak coordinator] in coordinator?.parent.text = $0 }
        view.onSubmit = { [weak coordinator] in coordinator?.parent.onSubmit?($0) }
    }
    public static func dismantleUIView(_ view: SXXWSearchInput, coordinator: Coordinator) { view.onTextChanged = nil; view.onSubmit = nil }
}

public struct SXXWSecureInputView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    @Binding public var text: String
    @Binding public var isVisible: Bool
    public var label: String?
    public var visibilityAccessibleName: String
    public var isReadOnly: Bool
    public init(text: Binding<String>, isVisible: Binding<Bool>, label: String? = nil, visibilityAccessibleName: String,
                isReadOnly: Bool = false, theme: SXXWUIKitTheme? = nil) {
        _text = text; _isVisible = isVisible; self.label = label; self.visibilityAccessibleName = visibilityAccessibleName; self.isReadOnly = isReadOnly; self._theme = SXXWThemeSource(theme)
    }
    public final class Coordinator { var parent: SXXWSecureInputView; init(_ parent: SXXWSecureInputView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWSecureInput, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWSecureInput { SXXWSecureInput(text: text, label: label, isVisible: isVisible, visibilityAccessibleName: visibilityAccessibleName, theme: theme) }
    public func updateUIView(_ view: SXXWSecureInput, context: Context) {
        context.coordinator.parent = self
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.label = label; view.isEnabled = isEnabled; view.isReadOnly = isReadOnly
        view.visibilityButton.accessibilityLabel = visibilityAccessibleName
        view.setText(text); view.setSecure(!isVisible)
        let coordinator = context.coordinator
        view.onTextChanged = { [weak coordinator] in coordinator?.parent.text = $0 }
        view.onVisibilityChanged = { [weak coordinator] in coordinator?.parent.isVisible = $0 }
    }
    public static func dismantleUIView(_ view: SXXWSecureInput, coordinator: Coordinator) { view.onTextChanged = nil; view.onVisibilityChanged = nil }
}

public struct SXXWCheckboxView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    @Binding public var value: Bool
    public var label: String
    public init(_ label: String, value: Binding<Bool>, theme: SXXWUIKitTheme? = nil) { self.label = label; _value = value; self._theme = SXXWThemeSource(theme) }
    public final class Coordinator { var parent: SXXWCheckboxView; init(_ parent: SXXWCheckboxView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWCheckbox, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWCheckbox { SXXWCheckbox(value: value, label: label, theme: theme) }
    public func updateUIView(_ view: SXXWCheckbox, context: Context) {
        context.coordinator.parent = self; view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.value = value; view.label = label; view.isEnabled = isEnabled
        let coordinator = context.coordinator; view.onValueChanged = { [weak coordinator] in coordinator?.parent.value = $0 }
    }
    public static func dismantleUIView(_ view: SXXWCheckbox, coordinator: Coordinator) { view.onValueChanged = nil }
}

public struct SXXWSwitchView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    @Binding public var value: Bool
    public var accessibleName: String
    public var size: SXXWSwitchSize
    public init(value: Binding<Bool>, accessibleName: String, size: SXXWSwitchSize = .medium, theme: SXXWUIKitTheme? = nil) {
        _value = value; self.accessibleName = accessibleName; self.size = size; self._theme = SXXWThemeSource(theme)
    }
    public final class Coordinator { var parent: SXXWSwitchView; init(_ parent: SXXWSwitchView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWSwitch, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWSwitch { SXXWSwitch(value: value, size: size, accessibleName: accessibleName, theme: theme) }
    public func updateUIView(_ view: SXXWSwitch, context: Context) {
        context.coordinator.parent = self; view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.value = value; view.size = size; view.isEnabled = isEnabled; view.accessibilityLabel = accessibleName
        let coordinator = context.coordinator; view.onValueChanged = { [weak coordinator] in coordinator?.parent.value = $0 }
    }
    public static func dismantleUIView(_ view: SXXWSwitch, coordinator: Coordinator) { view.onValueChanged = nil }
}

public struct SXXWSegmentedView<Value: Hashable>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Binding public var value: Value?
    public let options: [SXXWElementOption<Value>]
    public var variant: SXXWSegmentedVariant
    public var size: SXXWSegmentedSize
    public var onReselect: ((Value) -> Void)?
    public init(options: [SXXWElementOption<Value>], value: Binding<Value?>, variant: SXXWSegmentedVariant = .brand, size: SXXWSegmentedSize = .small,
                theme: SXXWUIKitTheme? = nil, onReselect: ((Value) -> Void)? = nil) {
        precondition(Set(options.map(\.value)).count == options.count)
        self.options = options; _value = value; self.variant = variant; self.size = size; self._theme = SXXWThemeSource(theme); self.onReselect = onReselect
    }
    public final class Coordinator { var parent: SXXWSegmentedView; init(_ parent: SXXWSegmentedView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWSegmented<Value>, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWSegmented<Value> { try! SXXWSegmented(options: options, value: value, variant: variant, theme: theme) }
    public func updateUIView(_ view: SXXWSegmented<Value>, context: Context) {
        context.coordinator.parent = self; view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; try? view.setOptions(options); view.value = value; view.variant = variant; view.size = size; view.isEnabled = context.environment.isEnabled
        let coordinator = context.coordinator
        view.onValueChanged = { [weak coordinator] in coordinator?.parent.value = $0 }
        view.onReselect = { [weak coordinator] in coordinator?.parent.onReselect?($0) }
    }
    public static func dismantleUIView(_ view: SXXWSegmented<Value>, coordinator: Coordinator) { view.onValueChanged = nil; view.onReselect = nil }
}

/// UIKit owns this modal's renderer, actions, dismissal and one result channel.
/// Keep the controller factory stable; `update` patches existing host content.
public struct SXXWModalHost<Value>: UIViewControllerRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Binding public var isPresented: Bool
    private let make: (SXXWUIKitTheme, @escaping (SXXWPresentationResult<Value>) -> Void) -> SXXWDialogController<Value>
    private let update: (SXXWDialogController<Value>) -> Void
    private let onResult: (SXXWPresentationResult<Value>) -> Void
    public init(isPresented: Binding<Bool>, theme: SXXWUIKitTheme? = nil,
                make: @escaping (@escaping (SXXWPresentationResult<Value>) -> Void) -> SXXWDialogController<Value>,
                update: @escaping (SXXWDialogController<Value>) -> Void = { _ in },
                onResult: @escaping (SXXWPresentationResult<Value>) -> Void) {
        self.init(isPresented: isPresented, theme: theme, make: { _, result in make(result) },
                  update: update, onResult: onResult)
    }

    public init(isPresented: Binding<Bool>, theme: SXXWUIKitTheme? = nil,
                make: @escaping (SXXWUIKitTheme, @escaping (SXXWPresentationResult<Value>) -> Void) -> SXXWDialogController<Value>,
                update: @escaping (SXXWDialogController<Value>) -> Void = { _ in }, onResult: @escaping (SXXWPresentationResult<Value>) -> Void) {
        _isPresented = isPresented; self._theme = SXXWThemeSource(theme); self.make = make; self.update = update; self.onResult = onResult
    }
    @MainActor public final class Coordinator {
        var parent: SXXWModalHost
        var active: SXXWDialogController<Value>?
        var generation = 0
        var isDismantled = false
        init(_ parent: SXXWModalHost) { self.parent = parent }
        func synchronize(_ host: UIViewController) {
            guard !isDismantled, let theme = host.view.sxxwTheme else { return }
            if let active {
                active.prefersReducedMotion = parent.reducedMotion; active.setTheme(theme); parent.update(active)
                if !parent.isPresented { active.cancel(.programmatic) }
            } else if parent.isPresented {
                generation += 1; let request = generation
                DispatchQueue.main.async { [weak host, weak self] in
                    guard let host, let self, !self.isDismantled, self.generation == request,
                          self.parent.isPresented, host.view.window != nil, self.active == nil,
                          let theme = host.view.sxxwTheme else { return }
                    let controller = self.parent.make(theme) { [self] result in
                        // Keep the waiter alive through the native dismissal. After teardown,
                        // stop Binding writes but still deliver exactly one presentation result.
                        if self.generation == request {
                            self.active = nil
                            if !self.isDismantled { self.parent.isPresented = false }
                        }
                        self.parent.onResult(result)
                    }
                    // UIKit may present from an ancestor outside this SwiftUI scope.
                    controller.setTheme(theme)
                    controller.prefersReducedMotion = self.parent.reducedMotion
                    self.active = controller
                    host.present(controller, animated: true)
                }
            }
        }
    }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIViewController(context: Context) -> UIViewController {
        let host = SXXWPresentationAnchorController()
        host.view.sxxwTheme = theme
        let coordinator = context.coordinator
        host.onReady = { [weak host, weak coordinator] in
            if let host { coordinator?.synchronize(host) }
        }
        return host
    }
    public func updateUIViewController(_ host: UIViewController, context: Context) {
        context.coordinator.parent = self
        host.view.sxxwTheme = theme
        context.coordinator.synchronize(host)
    }
    public static func dismantleUIViewController(_ host: UIViewController, coordinator: Coordinator) {
        coordinator.isDismantled = true
        coordinator.generation += 1
        let active = coordinator.active; coordinator.active = nil
        active?.cancel(.hostRemoved, animated: false)
    }
}

@MainActor
private final class SXXWPresentationAnchorController: UIViewController {
    var onReady: (() -> Void)?
    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); onReady?() }
}
#endif
