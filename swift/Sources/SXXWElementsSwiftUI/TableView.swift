#if os(iOS) && canImport(SwiftUI)
import SwiftUI
import UIKit
import SXXWElementsUIKit
import SXXWThemeSwiftUI

/// Hosts the UIKit table in place. The caller owns the sections and commits
/// toggle changes by supplying updated rows in response to an action.
@MainActor
public struct SXXWTableView: UIViewControllerRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    private let sections: [SXXWTableSection]
    private let emptyText: String?
    private let initialScrollRowID: String?
    private let onAction: (SXXWTableAction) -> Void

    public init(sections: [SXXWTableSection], emptyText: String? = nil, initialScrollRowID: String? = nil,
                theme: SXXWUIKitTheme? = nil, onAction: @escaping (SXXWTableAction) -> Void = { _ in }) {
        self._theme = SXXWThemeSource(theme)
        self.sections = sections
        self.emptyText = emptyText
        self.initialScrollRowID = initialScrollRowID
        self.onAction = onAction
    }

    public func makeUIViewController(context: Context) -> SXXWTableViewController {
        SXXWTableViewController(sections: sections, emptyText: emptyText, initialScrollRowID: initialScrollRowID, theme: theme)
    }

    public func updateUIViewController(_ controller: SXXWTableViewController, context: Context) {
        let enabled = context.environment.isEnabled
        controller.onAction = enabled ? onAction : nil
        controller.isEnabled = enabled
        controller.view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft
            ? .forceRightToLeft : .forceLeftToRight
        let active = theme
        if controller.theme !== active { controller.setTheme(active) }
        controller.update(sections: sections, emptyText: emptyText)
    }

    public static func dismantleUIViewController(_ controller: SXXWTableViewController, coordinator: ()) {
        controller.onAction = nil
        controller.stopObservingTheme()
    }
}
#endif
