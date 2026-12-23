#if os(iOS)
import UIKit
import SXXWThemeUIKit

extension SXXWSystemElements {
    /// Apply once in viewDidLoad. The appearance belongs to this item, never to the shared bar.
    public static func applyListPage(to page: UIViewController) {
        page.view.backgroundColor = SXXWSystemTheme.Colors.groupedBackground
        let item = page.navigationItem
        item.largeTitleDisplayMode = .never
        if #available(iOS 14.0, *) { item.backButtonDisplayMode = .minimal }

        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = .clear
        appearance.shadowColor = .clear
        item.standardAppearance = appearance
        item.scrollEdgeAppearance = appearance
        item.compactAppearance = appearance
        if #available(iOS 15.0, *) { item.compactScrollEdgeAppearance = appearance }

        // Keep the native scroll edge and glass controls on newer systems. On older
        // systems, prevent rows from showing through the title while scrolling.
        if #unavailable(iOS 26.0) { page.edgesForExtendedLayout.remove(.top) }
    }

    public static func groupedList(estimatedRowHeight: CGFloat = 50) -> UITableView {
        let table = UITableView(frame: .zero, style: .insetGrouped)
        configureGroupedList(table, estimatedRowHeight: estimatedRowHeight)
        return table
    }

    /// For an existing inset-grouped table, including a UITableViewController's root view.
    public static func configureGroupedList(_ table: UITableView, estimatedRowHeight: CGFloat = 50) {
        table.backgroundColor = SXXWSystemTheme.Colors.groupedBackground
        table.separatorStyle = .singleLine
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = estimatedRowHeight
    }

    /// Custom cards own their spacing and separators. Keep the table's header pinning policy.
    public static func configureCardList(_ table: UITableView, estimatedRowHeight: CGFloat) {
        table.backgroundColor = .clear
        table.separatorStyle = .none
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = estimatedRowHeight
        if #available(iOS 15.0, *) { table.sectionHeaderTopPadding = 0 }
    }

    /// Preserve the cell's native layout, fonts and accessories while allowing localized text to wrap.
    @available(iOS 14.0, *)
    public static func listContent(for cell: UITableViewCell) -> UIListContentConfiguration {
        var content = cell.defaultContentConfiguration()
        content.textProperties.numberOfLines = 0
        content.secondaryTextProperties.numberOfLines = 0
        content.secondaryTextProperties.color = SXXWSystemTheme.Colors.secondaryLabel
        return content
    }
}
#endif
