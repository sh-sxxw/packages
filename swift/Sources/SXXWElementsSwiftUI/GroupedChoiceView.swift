#if os(iOS) && canImport(SwiftUI)
import SwiftUI
import SXXWElementsUIKit
import SXXWThemeSwiftUI

/// A single selection across groups. The host owns selection and disclosure state.
@MainActor
public struct SXXWGroupedChoiceView: View {
    private let groups: [SXXWChoiceGroup]
    private let selection: String?
    @Binding private var expandedGroupIDs: Set<String>
    private let theme: SXXWUIKitTheme?
    private let onSelect: (String) -> Void

    public init(groups: [SXXWChoiceGroup], selection: String?, expandedGroupIDs: Binding<Set<String>>,
                theme: SXXWUIKitTheme? = nil, onSelect: @escaping (String) -> Void) {
        self.groups = groups
        self.selection = selection
        self._expandedGroupIDs = expandedGroupIDs
        self.theme = theme
        self.onSelect = onSelect
    }

    public var body: some View {
        let choice = SXXWGroupedChoice(groups: groups, selection: selection, expandedGroupIDs: expandedGroupIDs)
        SXXWTableView(sections: choice.sections, theme: theme) { action in
            switch choice.action(for: action) {
            case .select(let id):
                onSelect(id)
            case .setExpanded(let id, let expanded):
                var next = expandedGroupIDs
                if expanded { next.insert(id) } else { next.remove(id) }
                if next != expandedGroupIDs { expandedGroupIDs = next }
            case nil:
                break
            }
        }
    }
}
#endif
