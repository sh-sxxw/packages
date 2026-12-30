#if os(iOS)
import UIKit

public struct SXXWChoiceItem: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let image: UIImage?
    public let isEnabled: Bool

    public init(id: String, title: String, subtitle: String? = nil, image: UIImage? = nil, isEnabled: Bool = true) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.image = image
        self.isEnabled = isEnabled
    }
}

public struct SXXWChoiceGroup: Identifiable, Equatable {
    public let id: String
    public let header: String?
    public let footer: String?
    public let items: [SXXWChoiceItem]
    /// A nonempty title adds a disclosure row before this group's items.
    public let disclosureTitle: String?
    /// Localized current state on iOS 13–17. iOS 18 and later announce the system expansion state.
    public let disclosureAccessibilityValue: String?

    public init(id: String, header: String? = nil, footer: String? = nil,
                items: [SXXWChoiceItem], disclosureTitle: String? = nil,
                disclosureAccessibilityValue: String? = nil) {
        self.id = id
        self.header = header
        self.footer = footer
        self.items = items
        self.disclosureTitle = disclosureTitle
        self.disclosureAccessibilityValue = disclosureAccessibilityValue
    }
}

public enum SXXWGroupedChoiceAction: Equatable {
    case select(id: String)
    case setExpanded(id: String, isExpanded: Bool)
}

/// Supplies sections and interprets requests for an SXXWTableViewController.
/// Commit changes by creating a new value and updating the existing table.
public struct SXXWGroupedChoice: Equatable {
    public let sections: [SXXWTableSection]
    private let actions: [String: SXXWGroupedChoiceAction]

    /// Group and item IDs must be stable and unique across all groups, including collapsed ones.
    public init(groups: [SXXWChoiceGroup], selection: String?, expandedGroupIDs: Set<String>) {
        var ids = Set<String>()
        var actions = [String: SXXWGroupedChoiceAction]()
        sections = groups.map { group in
            precondition(ids.insert(group.id).inserted, "Duplicate choice ID: \(group.id)")
            var rows = [SXXWTableRow]()
            var showItems = true
            if let title = group.disclosureTitle, !title.isEmpty, !group.items.isEmpty {
                showItems = expandedGroupIDs.contains(group.id)
                var disclosure = SXXWTableRow(id: group.id, title: title, accessory: .disclosure)
                disclosure.disclosure = .init(isExpanded: showItems, accessibilityValue: group.disclosureAccessibilityValue)
                rows.append(disclosure)
                actions[group.id] = .setExpanded(id: group.id, isExpanded: !showItems)
            }
            for item in group.items {
                precondition(ids.insert(item.id).inserted, "Duplicate choice ID: \(item.id)")
                guard showItems else { continue }
                rows.append(.init(id: item.id, title: item.title, subtitle: item.subtitle,
                                  image: item.image, accessory: item.id == selection ? .checkmark : .none,
                                  isEnabled: item.isEnabled))
                if item.isEnabled { actions[item.id] = .select(id: item.id) }
            }
            return SXXWTableSection(id: group.id, header: group.header, footer: group.footer, rows: rows)
        }
        self.actions = actions
    }

    /// Selecting the checked item is still a user request. Hidden and disabled items have no action.
    public func action(for action: SXXWTableAction) -> SXXWGroupedChoiceAction? {
        guard case let .select(id) = action else { return nil }
        return actions[id]
    }
}
#endif
