#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
import SXXWElementsUIKit

/// A controlled month. The host accepts a day or page request by supplying updated pages.
public struct SXXWMonthGridView: UIViewRepresentable {
    @ObservedObject private var theme: SXXWUIKitTheme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion

    public var page: SXXWMonthGrid.Page
    public var previous: SXXWMonthGrid.Page?
    public var next: SXXWMonthGrid.Page?
    public var tintColor: UIColor?
    /// Foreground on a selected, filled hexagon. Nil uses the theme's date picker endpoint color.
    public var selectedTitleColor: UIColor?
    public var onSelect: ((Int) -> Void)?
    public var onPage: ((Int) -> Void)?

    /// Day requests are one-based. Page requests are -1 (previous) or +1 (next), including in RTL.
    public init(page: SXXWMonthGrid.Page,
                previous: SXXWMonthGrid.Page? = nil,
                next: SXXWMonthGrid.Page? = nil,
                tintColor: UIColor? = nil,
                selectedTitleColor: UIColor? = nil,
                theme: SXXWUIKitTheme,
                onSelect: ((Int) -> Void)? = nil,
                onPage: ((Int) -> Void)? = nil) {
        self.page = page
        self.previous = previous
        self.next = next
        self.tintColor = tintColor
        self.selectedTitleColor = selectedTitleColor
        self.theme = theme
        self.onSelect = onSelect
        self.onPage = onPage
    }

    public func makeUIView(context: Context) -> SXXWMonthGrid {
        SXXWMonthGrid(theme: theme)
    }

    public func updateUIView(_ view: SXXWMonthGrid, context: Context) {
        view.prefersReducedMotion = systemMotion || hostMotion
        if view.theme !== theme { view.setTheme(theme) }
        view.semanticContentAttribute = direction == .rightToLeft ? .forceRightToLeft : .forceLeftToRight
        view.tintColor = tintColor
        view.selectedTitleColor = selectedTitleColor
        view.isEnabled = enabled
        view.onSelect = onSelect
        view.onPage = onPage
        view.update(page, previous: previous, next: next,
                    animated: view.window != nil && !context.transaction.disablesAnimations)
    }

    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWMonthGrid, context: Context) -> CGSize? {
        let width = proposal.width ?? 0
        return uiView.sizeThatFits(CGSize(width: width.isFinite ? width : 0, height: 0))
    }

    public static func dismantleUIView(_ view: SXXWMonthGrid, coordinator: ()) {
        view.onSelect = nil
        view.onPage = nil
    }
}
#endif
