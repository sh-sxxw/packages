#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
import SXXWElementsUIKit
import SXXWThemeSwiftUI

public struct SXXWBadgeView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var text: String
    public var kind: SXXWBadgeKind
    public init(_ text: String, kind: SXXWBadgeKind = .info, theme: SXXWUIKitTheme? = nil) { self.text = text; self.kind = kind; self._theme = SXXWThemeSource(theme) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWBadge, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWBadge { SXXWBadge(text, kind: kind, theme: theme) }
    public func updateUIView(_ view: SXXWBadge, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.text = text; view.kind = kind }
}

public struct SXXWDividerView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var axis: NSLayoutConstraint.Axis
    public var thickness: CGFloat
    public var inset: CGFloat
    public init(axis: NSLayoutConstraint.Axis = .horizontal, thickness: CGFloat = 1, inset: CGFloat = 0, theme: SXXWUIKitTheme? = nil) {
        precondition(thickness.isFinite && thickness > 0 && inset.isFinite && inset >= 0)
        self.axis = axis; self.thickness = thickness; self.inset = inset; self._theme = SXXWThemeSource(theme)
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWDivider, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWDivider { SXXWDivider(axis: axis, theme: theme) }
    public func updateUIView(_ view: SXXWDivider, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.axis = axis; view.thickness = thickness; view.inset = inset }
}

/// The content factory runs once; updateContent refreshes that same native content object.
public struct SXXWCardView<Content: UIView>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var padding: CGFloat
    public var showsBorder: Bool
    private let makeContent: () -> Content
    private let updateContent: (Content) -> Void
    public var style: ((SXXWCard, SXXWResolvedTheme) -> Void)?
    public init(padding: CGFloat = 16, showsBorder: Bool = false, theme: SXXWUIKitTheme? = nil, makeContent: @escaping () -> Content, updateContent: @escaping (Content) -> Void = { _ in }, style: ((SXXWCard, SXXWResolvedTheme) -> Void)? = nil) {
        self.style = style; precondition(padding.isFinite && padding >= 0)
        self.padding = padding; self.showsBorder = showsBorder; self._theme = SXXWThemeSource(theme); self.makeContent = makeContent; self.updateContent = updateContent
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWCard, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWCard { SXXWCard(content: makeContent(), padding: padding, theme: theme) }
    public func updateUIView(_ view: SXXWCard, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.padding = padding; view.showsBorder = showsBorder; view.configureStyle = style; if let content = view.content as? Content { updateContent(content) } }
}

public struct SXXWProgressView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var accessibleName: String
    public var isAnimating: Bool
    public init(accessibleName: String, isAnimating: Bool = true, theme: SXXWUIKitTheme? = nil) { self.accessibleName = accessibleName; self.isAnimating = isAnimating; self._theme = SXXWThemeSource(theme) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWProgress, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWProgress { SXXWProgress(accessibleName: accessibleName, theme: theme) }
    public func updateUIView(_ view: SXXWProgress, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.accessibilityLabel = accessibleName; view.isAnimating = isAnimating }
}

public struct SXXWStateElementView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var title: String
    public var message: String?
    public var kind: SXXWStateKind
    public var actionTitle: String?
    public var action: (() -> Void)?
    public init(kind: SXXWStateKind = .empty, title: String, message: String? = nil, actionTitle: String? = nil,
                theme: SXXWUIKitTheme? = nil, action: (() -> Void)? = nil) {
        self.kind = kind; self.title = title; self.message = message; self.actionTitle = actionTitle; self._theme = SXXWThemeSource(theme); self.action = action
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWStateView, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWStateView { SXXWStateView(kind: kind, title: title, message: message, actionTitle: actionTitle, loadingAccessibleName: title, theme: theme) }
    public func updateUIView(_ view: SXXWStateView, context: Context) {
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.kind = kind; view.titleLabel.text = title; view.messageLabel.text = message; view.messageLabel.isHidden = message == nil
        view.actionButton.title = actionTitle ?? ""; view.actionButton.isHidden = actionTitle == nil; view.actionButton.onPress = action; view.actionButton.isEnabled = context.environment.isEnabled
        view.progress.accessibilityLabel = title
    }
    public static func dismantleUIView(_ view: SXXWStateView, coordinator: ()) { view.actionButton.onPress = nil }
}

public struct SXXWSkeletonBlockView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var height: CGFloat
    public init(height: CGFloat = 16, theme: SXXWUIKitTheme? = nil) { precondition(height.isFinite && height > 0); self.height = height; self._theme = SXXWThemeSource(theme) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWSkeleton, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWSkeleton { SXXWSkeleton(height: height, theme: theme) }
    public func updateUIView(_ view: SXXWSkeleton, context: Context) {
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme)
        if let heightConstraint = view.constraints.first(where: { $0.firstAttribute == .height && $0.secondItem == nil }) { heightConstraint.constant = height }
    }
}

public struct SXXWSkeletonContentView<Content: UIView, Placeholder: UIView>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var isLoading: Bool
    public var animates: Bool
    private let makeContent: () -> Content
    private let makePlaceholder: () -> Placeholder
    private let updateContent: (Content) -> Void
    public init(isLoading: Bool, animates: Bool = true, theme: SXXWUIKitTheme? = nil, makePlaceholder: @escaping () -> Placeholder,
                makeContent: @escaping () -> Content, updateContent: @escaping (Content) -> Void = { _ in }) {
        self.isLoading = isLoading; self.animates = animates; self._theme = SXXWThemeSource(theme); self.makeContent = makeContent; self.makePlaceholder = makePlaceholder; self.updateContent = updateContent
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWSkeletonView, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWSkeletonView { SXXWSkeletonView(isLoading: isLoading, skeleton: makePlaceholder(), content: makeContent(), theme: theme) }
    public func updateUIView(_ view: SXXWSkeletonView, context: Context) {
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.animates = animates; view.isLoading = isLoading
        if let content = view.content as? Content { updateContent(content) }
    }
}

public struct SXXWOverlayView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var usesBlur: Bool
    public var opacity: CGFloat?
    public var onBackgroundPress: () -> Void
    public init(usesBlur: Bool = false, opacity: CGFloat? = nil, theme: SXXWUIKitTheme? = nil, onBackgroundPress: @escaping () -> Void) {
        self.usesBlur = usesBlur; self.opacity = opacity; self._theme = SXXWThemeSource(theme); self.onBackgroundPress = onBackgroundPress
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWOverlay, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWOverlay { SXXWOverlay(theme: theme) }
    public func updateUIView(_ view: SXXWOverlay, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.usesBlur = usesBlur; view.opacity = opacity; view.onBackgroundPress = onBackgroundPress }
    public static func dismantleUIView(_ view: SXXWOverlay, coordinator: ()) { view.onBackgroundPress = nil }
}

public struct SXXWAppBarView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    public var title: String
    public var leadingTitle: String?
    public var onLeading: (() -> Void)?
    private let configure: (SXXWAppBar) -> Void
    public init(title: String, leadingTitle: String? = nil, theme: SXXWUIKitTheme? = nil,
                onLeading: (() -> Void)? = nil, configure: @escaping (SXXWAppBar) -> Void = { _ in }) {
        self.title = title; self.leadingTitle = leadingTitle; self._theme = SXXWThemeSource(theme); self.onLeading = onLeading; self.configure = configure
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWAppBar, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWAppBar { SXXWAppBar(title: title, leadingTitle: leadingTitle, theme: theme) }
    public func updateUIView(_ view: SXXWAppBar, context: Context) {
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.titleLabel.text = title; view.leadingButton.title = leadingTitle ?? ""; view.leadingButton.isHidden = leadingTitle == nil
        view.onLeadingPress = onLeading; configure(view)
    }
    public static func dismantleUIView(_ view: SXXWAppBar, coordinator: ()) { view.onLeadingPress = nil }
}

public struct SXXWTabBarView<Value: Hashable>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Binding public var value: Value?
    public var options: [SXXWElementOption<Value>]
    public var isScrollable: Bool
    public var showDivider: Bool
    public var onReselect: ((Value) -> Void)?
    public init(options: [SXXWElementOption<Value>], value: Binding<Value?>, isScrollable: Bool = true, showDivider: Bool = true,
                theme: SXXWUIKitTheme? = nil, onReselect: ((Value) -> Void)? = nil) {
        precondition(Set(options.map(\.value)).count == options.count)
        self.options = options; _value = value; self.isScrollable = isScrollable; self.showDivider = showDivider; self._theme = SXXWThemeSource(theme); self.onReselect = onReselect
    }
    public final class Coordinator { var parent: SXXWTabBarView; init(_ parent: SXXWTabBarView) { self.parent = parent } }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWTabBar<Value>, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWTabBar<Value> { try! SXXWTabBar(options: options, value: value, theme: theme) }
    public func updateUIView(_ view: SXXWTabBar<Value>, context: Context) {
        context.coordinator.parent = self; view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; try? view.setOptions(options); view.value = value; view.isScrollable = isScrollable; view.showDivider = showDivider; view.isEnabled = context.environment.isEnabled
        let coordinator = context.coordinator
        view.onValueChanged = { [weak coordinator] in coordinator?.parent.value = $0 }
        view.onReselect = { [weak coordinator] in coordinator?.parent.onReselect?($0) }
    }
    public static func dismantleUIView(_ view: SXXWTabBar<Value>, coordinator: Coordinator) { view.onValueChanged = nil; view.onReselect = nil }
}

public struct SXXWLayerStackView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    private let makeLayers: (SXXWLayers) -> Void
    private let updateLayers: (SXXWLayers) -> Void
    public init(theme: SXXWUIKitTheme? = nil, makeLayers: @escaping (SXXWLayers) -> Void, updateLayers: @escaping (SXXWLayers) -> Void = { _ in }) {
        self._theme = SXXWThemeSource(theme); self.makeLayers = makeLayers; self.updateLayers = updateLayers
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWLayers, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWLayers { let view = SXXWLayers(theme: theme); makeLayers(view); return view }
    public func updateUIView(_ view: SXXWLayers, context: Context) { view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; updateLayers(view) }
}
#endif

#if canImport(UIKit) && canImport(SwiftUI)
public struct SXXWMenuView<Value: Hashable>: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    private var reducedMotion: Bool { systemReducedMotion || hostReducedMotion }
    @Environment(\.isEnabled) private var isEnabled
    public var title: String
    public var options: [SXXWElementOption<Value>]
    public var onSelect: (Value) -> Void
    public init(_ title: String, options: [SXXWElementOption<Value>], theme: SXXWUIKitTheme? = nil, onSelect: @escaping (Value) -> Void) {
        precondition(Set(options.map(\.value)).count == options.count)
        self.title = title; self.options = options; self._theme = SXXWThemeSource(theme); self.onSelect = onSelect
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWMenuButton<Value>, context: Context) -> CGSize? { sxxwElementFittingSize(uiView, proposal: proposal) }
    public func makeUIView(context: Context) -> SXXWMenuButton<Value> { try! SXXWMenuButton(title, options: options, theme: theme) }
    public func updateUIView(_ view: SXXWMenuButton<Value>, context: Context) {
        view.prefersReducedMotion = reducedMotion; view.setTheme(theme); view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; view.title = title; try? view.setOptions(options); view.isEnabled = isEnabled; view.onSelect = onSelect
    }
    public static func dismantleUIView(_ view: SXXWMenuButton<Value>, coordinator: ()) { view.onSelect = nil }
}
#endif
