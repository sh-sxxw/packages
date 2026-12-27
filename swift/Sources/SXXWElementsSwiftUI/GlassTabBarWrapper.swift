#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
@_exported import SXXWElementsUIKit
@_exported import SXXWThemeSwiftUI

/// A Binding/environment adapter for the single UIKit glass implementation.
public struct SXXWLiquidGlassTabBarView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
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
                isActive: Bool = true,reduceTransparency: Bool = false,theme: SXXWUIKitTheme? = nil,onSelected: ((Int) -> Void)? = nil) {
        precondition(!tabs.isEmpty && tabs.indices.contains(selectedIndex.wrappedValue), "Glass tabs and selectedIndex must be valid")
        self.tabs = tabs; _selectedIndex = selectedIndex; self.materialMode = materialMode
        self.isActive = isActive; self.reduceTransparency = reduceTransparency; self._theme = SXXWThemeSource(theme); self.onSelected = onSelected
    }
    @MainActor public final class Coordinator {
        var parent: SXXWLiquidGlassTabBarView
        weak var nativeView: SXXWLiquidGlassTabBar?
        init(_ parent: SXXWLiquidGlassTabBarView) { self.parent = parent }

        func selected(_ index: Int) {
            guard let view = nativeView else { return }
            let committed = parent.selectedIndex
            let hadPendingSelection = view.pendingPresentationIndex != nil
            synchronizeSelection(on: view)

            if index == committed {
                if hadPendingSelection {
                    view.cancelPendingPresentation()
                    return
                }
                publishSelection(index, on: view)
                return
            }

            view.presentSelection(index) { [weak self, weak view] requested in
                guard let self, let view, self.nativeView === view else { return }
                // The binding may change before SwiftUI calls updateUIView.
                guard self.parent.selectedIndex == committed else {
                    self.synchronizeSelection(on: view)
                    return
                }
                self.publishSelection(requested, on: view)
            }
        }

        private func publishSelection(_ index: Int, on view: SXXWLiquidGlassTabBar) {
            parent.selectedIndex = index
            parent.onSelected?(index)
            if nativeView === view { synchronizeSelection(on: view) }
        }

        fileprivate func synchronizeSelection(on view: SXXWLiquidGlassTabBar) {
            let committed = parent.selectedIndex
            guard view.tabs.indices.contains(committed), view.selectedIndex != committed else { return }
            view.selectedIndex = committed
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
        if view.tabs == tabs {
            context.coordinator.synchronizeSelection(on: view)
        } else {
            try! view.setTabs(tabs,selectedIndex: selectedIndex)
        }
        if view.isEnabled != isEnabled { view.isEnabled = isEnabled }
        if view.isActive != isActive { view.isActive = isActive }
        let direction: UISemanticContentAttribute = layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight
        if view.semanticContentAttribute != direction {
            view.semanticContentAttribute = direction
            view.setNeedsLayout()
        }
        if view.reduceTransparency != reduceTransparency { view.reduceTransparency = reduceTransparency }
        if view.materialMode != materialMode { view.materialMode = materialMode }
        if view.theme !== theme { view.setTheme(theme) }
        let prefersReducedMotion = systemReducedMotion || hostReducedMotion
        if view.prefersReducedMotion != prefersReducedMotion { view.prefersReducedMotion = prefersReducedMotion }
    }
    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize,uiView: SXXWLiquidGlassTabBar,context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? uiView.bounds.width,height: uiView.intrinsicContentSize.height)
    }
    public static func dismantleUIView(_ view: SXXWLiquidGlassTabBar,coordinator: Coordinator) {
        coordinator.nativeView = nil
        view.onSelected = nil
        view.isActive = false
    }
}
#endif
