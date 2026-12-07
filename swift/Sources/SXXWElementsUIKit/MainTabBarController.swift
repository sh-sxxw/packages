#if canImport(UIKit)
import UIKit

/// A host-defined top-level destination shared by the UIKit and SwiftUI entry points.
public struct SXXWMainTab<ID: Hashable>: Identifiable, Equatable {
    public let id: ID
    public let title: String
    public let image: UIImage?
    public let selectedImage: UIImage?
    public let accessibilityIdentifier: String?

    public init(id: ID, title: String, image: UIImage? = nil, selectedImage: UIImage? = nil,
                accessibilityIdentifier: String? = nil) {
        self.id = id
        self.title = title
        self.image = image
        self.selectedImage = selectedImage
        self.accessibilityIdentifier = accessibilityIdentifier
    }
}

public enum SXXWMainTabError: Error, Equatable {
    case invalidTabCount(Int)
    case emptyTitle
    case duplicateID
    case duplicatePage
    case pageAlreadyContained
    case missingSelection
}

@MainActor
private final class SXXWMainTabSelectionDelegate: NSObject, UITabBarControllerDelegate {
    var shouldSelect: ((UIViewController) -> Bool)?

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        shouldSelect?(viewController) ?? false
    }
}

/// A page container using the default system tab bar and its adaptive placement.
/// Use `setTabs` and `select` to configure the container, and `onSelectionRequested`
/// for user events. The container owns its UIKit delegate.
@MainActor
public final class SXXWMainTabBarController<ID: Hashable>: UITabBarController {
    private let selectionDelegate = SXXWMainTabSelectionDelegate()
    private var destinations: [(tab: SXXWMainTab<ID>, page: UIViewController)] = []

    /// Called before a user activation, including reselection. Return false to keep the current tab.
    public var onSelectionRequested: ((ID) -> Bool)?

    public var selectedID: ID? {
        destinations.first { $0.page === selectedViewController }?.tab.id
    }

    public init(tabs: [(tab: SXXWMainTab<ID>, page: UIViewController)], selectedID: ID) throws {
        super.init(nibName: nil, bundle: nil)
        try setTabs(tabs, selectedID: selectedID)
        selectionDelegate.shouldSelect = { [weak self] page in
            guard let self, let id = self.destinations.first(where: { $0.page === page })?.tab.id else { return false }
            let accepted = self.onSelectionRequested?(id) ?? true
            return accepted && self.destinations.contains { $0.tab.id == id && $0.page === page }
        }
        delegate = selectionDelegate
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("Use init(tabs:selectedID:)") }

    /// Configures one to five direct destinations. Reuse each page controller to retain its state.
    /// Validation happens before changing any tab items or selection.
    public func setTabs(_ tabs: [(tab: SXXWMainTab<ID>, page: UIViewController)], selectedID: ID) throws {
        guard (1...5).contains(tabs.count) else { throw SXXWMainTabError.invalidTabCount(tabs.count) }
        guard tabs.allSatisfy({ !$0.tab.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            throw SXXWMainTabError.emptyTitle
        }
        guard Set(tabs.map(\.tab.id)).count == tabs.count else { throw SXXWMainTabError.duplicateID }
        let pages = tabs.map(\.page)
        let pageIdentities = pages.map(ObjectIdentifier.init)
        guard Set(pageIdentities).count == pages.count else { throw SXXWMainTabError.duplicatePage }
        var ancestry: Set<ObjectIdentifier> = [ObjectIdentifier(self)]
        var ancestor = parent
        while let controller = ancestor {
            ancestry.insert(ObjectIdentifier(controller))
            ancestor = controller.parent
        }
        guard ancestry.isDisjoint(with: pageIdentities),
              pages.allSatisfy({ $0.parent == nil || $0.parent === self }) else {
            throw SXXWMainTabError.pageAlreadyContained
        }
        guard let selectedPage = tabs.first(where: { $0.tab.id == selectedID })?.page else {
            throw SXXWMainTabError.missingSelection
        }

        for (tab, page) in tabs where !destinations.contains(where: { $0.tab == tab && $0.page === page }) {
            let existingItem = page.tabBarItem
            let item = existingItem ?? UITabBarItem()
            item.title = tab.title
            item.image = tab.image
            item.selectedImage = tab.selectedImage
            item.accessibilityIdentifier = tab.accessibilityIdentifier
            if existingItem == nil { page.tabBarItem = item }
        }
        destinations = tabs
        if viewControllers?.map(ObjectIdentifier.init) != pageIdentities {
            setViewControllers(pages, animated: false)
        }
        if selectedViewController !== selectedPage { selectedViewController = selectedPage }
    }

    /// Selects a visible destination without emitting a user selection request.
    @discardableResult
    public func select(_ id: ID) -> Bool {
        guard let page = destinations.first(where: { $0.tab.id == id })?.page else { return false }
        if selectedViewController !== page { selectedViewController = page }
        return true
    }
}
#endif
