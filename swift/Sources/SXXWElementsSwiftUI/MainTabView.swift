#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import UIKit
import SXXWElementsUIKit
import SXXWThemeSwiftUI

/// Hosts one SwiftUI page per ID in the same system tab container used by UIKit.
/// Supply page-specific environment objects and other dependencies in the page builder.
@MainActor
public struct SXXWMainTabView<ID: Hashable, Page: View>: UIViewControllerRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    private let tabs: [SXXWMainTab<ID>]
    @Binding private var selection: ID
    private let onSelected: ((ID) -> Void)?
    private let page: (ID) -> Page

    public init(tabs: [SXXWMainTab<ID>], selection: Binding<ID>, onSelected: ((ID) -> Void)? = nil,
                @ViewBuilder page: @escaping (ID) -> Page) {
        self.init(tabs: tabs, selection: selection, theme: nil, onSelected: onSelected, page: page)
    }

    public init(tabs: [SXXWMainTab<ID>], selection: Binding<ID>, theme: SXXWUIKitTheme?,
                onSelected: ((ID) -> Void)? = nil,
                @ViewBuilder page: @escaping (ID) -> Page) {
        precondition((1...5).contains(tabs.count), "Main tab view requires one to five destinations")
        precondition(Set(tabs.map(\.id)).count == tabs.count, "Main tab destinations must have distinct IDs")
        precondition(tabs.allSatisfy { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty },
                     "Main tab destinations require titles")
        self._theme = SXXWThemeSource(theme)
        self.tabs = tabs
        _selection = selection
        self.onSelected = onSelected
        self.page = page
    }

    public func makeCoordinator() -> Coordinator { Coordinator(self) }

    public func makeUIViewController(context: Context) -> SXXWMainTabBarController<ID> {
        let coordinator = context.coordinator
        let pages = coordinator.pages(in: context.environment, theme: theme)
        let controller = try! SXXWMainTabBarController(tabs: pages, selectedID: visibleSelection)
        controller.view.sxxwTheme = theme
        controller.onSelectionRequested = { [weak coordinator, weak controller] id in
            guard let coordinator, let controller else { return false }
            return coordinator.select(id, in: controller)
        }
        return controller
    }

    public func updateUIViewController(_ controller: SXXWMainTabBarController<ID>, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        controller.view.sxxwTheme = theme
        let pages = coordinator.pages(in: context.environment, theme: theme)
        try! controller.setTabs(pages, selectedID: visibleSelection)
        controller.view.semanticContentAttribute = context.environment.layoutDirection == .rightToLeft
            ? .forceRightToLeft : .forceLeftToRight
    }

    public static func dismantleUIViewController(_ controller: SXXWMainTabBarController<ID>, coordinator: Coordinator) {
        controller.onSelectionRequested = nil
        coordinator.hosts.removeAll()
    }

    // A temporarily hidden selection stays in the host Binding. Showing the
    // destination again restores it unless the host has picked another tab.
    private var visibleSelection: ID {
        tabs.contains { $0.id == selection } ? selection : tabs[0].id
    }

    fileprivate struct HostedPage: View {
        let content: Page
        let environment: EnvironmentValues
        let theme: SXXWUIKitTheme

        var body: some View {
            content
                .environment(\.locale, environment.locale)
                .environment(\.layoutDirection, environment.layoutDirection)
                .environment(\.sxxwTheme, theme)
                .environmentObject(theme)
                .environment(\.sxxwReducedMotion, environment.sxxwReducedMotion)
                .disabled(!environment.isEnabled)
        }
    }

    @MainActor
    public final class Coordinator {
        fileprivate var parent: SXXWMainTabView
        fileprivate var hosts: [ID: UIHostingController<HostedPage>] = [:]
        private var isEnabled = true

        fileprivate init(_ parent: SXXWMainTabView) { self.parent = parent }

        fileprivate func pages(in environment: EnvironmentValues, theme: SXXWUIKitTheme) -> [(tab: SXXWMainTab<ID>, page: UIViewController)] {
            isEnabled = environment.isEnabled
            var nextHosts: [ID: UIHostingController<HostedPage>] = [:]
            let pages: [(tab: SXXWMainTab<ID>, page: UIViewController)] = parent.tabs.map { tab in
                let root = HostedPage(content: parent.page(tab.id), environment: environment, theme: theme)
                let host: UIHostingController<HostedPage>
                if let existing = hosts[tab.id] {
                    existing.rootView = root
                    host = existing
                } else {
                    host = UIHostingController(rootView: root)
                }
                nextHosts[tab.id] = host
                return (tab, host)
            }
            hosts = nextHosts
            return pages
        }

        fileprivate func select(_ id: ID, in controller: SXXWMainTabBarController<ID>) -> Bool {
            guard isEnabled else { return false }
            parent.selection = id
            parent.onSelected?(id)
            let committed = parent.visibleSelection
            guard committed == id else {
                controller.select(committed)
                return false
            }
            return true
        }
    }
}
#endif
