#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
@_exported import SXXWElementsUIKit
@_exported import SXXWThemeSwiftUI

/// A Binding/environment adapter for the single UIKit glass implementation.
public struct SXXWLiquidGlassTabBarView: UIViewRepresentable {
    @ObservedObject private var theme: SXXWUIKitTheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var systemReducedMotion
    @Environment(\.sxxwReducedMotion) private var hostReducedMotion
    @Binding public var selectedIndex: Int
    public var tabs: [SXXWLiquidGlassTab]
    public var materialMode: SXXWGlassMaterialMode
    public var isActive: Bool
    public var reduceTransparency: Bool
    public var onSelected: ((Int) -> Void)?
    public init(tabs: [SXXWLiquidGlassTab],selectedIndex: Binding<Int>,materialMode: SXXWGlassMaterialMode = .automatic,
                isActive: Bool = true,reduceTransparency: Bool = false,theme: SXXWUIKitTheme,onSelected: ((Int) -> Void)? = nil) {
        precondition(!tabs.isEmpty && tabs.indices.contains(selectedIndex.wrappedValue), "Glass tabs and selectedIndex must be valid")
        self.tabs = tabs; _selectedIndex = selectedIndex; self.materialMode = materialMode
        self.isActive = isActive; self.reduceTransparency = reduceTransparency; self.theme = theme; self.onSelected = onSelected
    }
    @MainActor public final class Coordinator {
        var parent: SXXWLiquidGlassTabBarView
        weak var nativeView: SXXWLiquidGlassTabBar?
        init(_ parent: SXXWLiquidGlassTabBarView) { self.parent = parent }
        func selected(_ index: Int) {
            parent.selectedIndex = index; parent.onSelected?(index)
            // SwiftUI may update the representable on a later turn. Read the
            // Binding back now so accepting/rejecting setters both settle onto
            // the current host value without an intermediate stale return.
            if let view = nativeView, view.tabs.indices.contains(parent.selectedIndex) { view.selectedIndex = parent.selectedIndex }
        }
    }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> SXXWLiquidGlassTabBar {
        let view = try! SXXWLiquidGlassTabBar(tabs: tabs,selectedIndex: selectedIndex,materialMode: materialMode,theme: theme)
        context.coordinator.nativeView = view
        view.onSelected = { [weak coordinator = context.coordinator] in coordinator?.selected($0) }
        return view
    }
    public func updateUIView(_ view: SXXWLiquidGlassTabBar,context: Context) {
        context.coordinator.parent = self
        context.coordinator.nativeView = view
        view.prefersReducedMotion = systemReducedMotion || hostReducedMotion
        view.semanticContentAttribute = layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight
        view.isEnabled = isEnabled; view.isActive = isActive
        view.reduceTransparency = reduceTransparency; view.materialMode = materialMode
        try! view.setTabs(tabs,selectedIndex: selectedIndex)
        view.setTheme(theme)
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWLiquidGlassTabBar,context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? uiView.bounds.width,height: uiView.intrinsicContentSize.height)
    }
    public static func dismantleUIView(_ view: SXXWLiquidGlassTabBar,coordinator: Coordinator) {
        coordinator.nativeView = nil
        view.onSelected = nil; view.isActive = false; view.cancelInteraction()
    }
}
#endif
