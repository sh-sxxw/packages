#if os(iOS)
import UIKit
import SXXWThemeUIKit

public enum SXXWTableAccessory: Equatable {
    case none, disclosure, externalLink, checkmark
    case toggle(Bool)
}

/// Row IDs are stable across moves and unique within the whole table.
public struct SXXWTableRow: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let value: String?
    public let image: UIImage?
    public let accessory: SXXWTableAccessory
    public let isEnabled: Bool
    /// Set to false for a read-only value with normal contrast. A switch handles its own activation.
    public let isSelectable: Bool
    public let isDestructive: Bool
    /// Only grouped choices turn a disclosure into an inline expansion control.
    struct Disclosure: Equatable {
        let isExpanded: Bool
        let accessibilityValue: String?
    }
    var disclosure: Disclosure?

    public init(id: String, title: String, subtitle: String? = nil, value: String? = nil,
                image: UIImage? = nil, accessory: SXXWTableAccessory = .none,
                isEnabled: Bool = true, isSelectable: Bool = true, isDestructive: Bool = false) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.value = value
        self.image = image
        self.accessory = accessory
        self.isEnabled = isEnabled
        if case .toggle = accessory { self.isSelectable = false }
        else { self.isSelectable = isSelectable }
        self.isDestructive = isDestructive
    }
}

public struct SXXWTableSection: Identifiable, Equatable {
    public let id: String
    public let header: String?
    public let footer: String?
    public let rows: [SXXWTableRow]

    public init(id: String, header: String? = nil, footer: String? = nil, rows: [SXXWTableRow]) {
        self.id = id
        self.header = header
        self.footer = footer
        self.rows = rows
    }
}

/// Only user requests are sent to the host. The next sections commit the result.
public enum SXXWTableAction: Equatable {
    case select(id: String)
    case toggle(id: String, isOn: Bool)
}

/// Set the font before UITableView measures the caption. Changing the system
/// label in willDisplay can make a wrapped footer overlap the preceding row.
@MainActor
private final class TableCaptionView: UITableViewHeaderFooterView {
    static let reuseID = "SXXWTableCaption"
    let caption = UILabel()

    // UIKit applies data-source titles to textLabel. Share the self-sizing
    // label so the title is not rendered a second time.
    override var textLabel: UILabel? { caption }

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        caption.numberOfLines = 0
        caption.adjustsFontForContentSizeCategory = true
        caption.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(caption)
        let guide = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            caption.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            caption.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            caption.topAnchor.constraint(equalTo: guide.topAnchor),
            caption.bottomAnchor.constraint(equalTo: guide.bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use init(reuseIdentifier:)") }

    func apply(_ theme: SXXWResolvedTheme, isHeader: Bool) {
        let inset = try! theme.spacing("s16")
        let gap = try! theme.spacing("s8")
        contentView.directionalLayoutMargins = .init(top: gap, leading: inset, bottom: gap, trailing: inset)
        caption.font = theme.font(isHeader ? .labelLarge : .bodySmall)
        caption.textColor = theme.color(.contentSecondary)
        caption.accessibilityTraits = isHeader ? [.staticText, .header] : .staticText
    }
}

/// A grouped, self-sizing business list. The host owns data and navigation.
@MainActor
public final class SXXWTableViewController: UITableViewController {
    public private(set) var sections: [SXXWTableSection]
    public private(set) var emptyText: String?
    public var onAction: ((SXXWTableAction) -> Void)?
    public var theme: SXXWUIKitTheme { binding.theme }
    public var isEnabled = true {
        didSet {
            guard isEnabled != oldValue, isViewLoaded else { return }
            tableView.isUserInteractionEnabled = isEnabled
            refreshVisibleRows()
        }
    }

    private let binding: SXXWThemeBinding
    private let emptyLabel = SXXWSystemElements.emptyLabel()
    private var lastTheme: SXXWResolvedTheme?
    private var rowRevision: UInt = 0
    private var pendingScrollRowID: String?
    private var pendingScrollPath: IndexPath?

    /// An initial selection can arrive with a later snapshot. Position it only once.
    public init(sections: [SXXWTableSection] = [], emptyText: String? = nil,
                initialScrollRowID: String? = nil, theme: SXXWUIKitTheme? = nil) {
        Self.validate(sections)
        self.sections = sections
        self.emptyText = emptyText
        pendingScrollRowID = initialScrollRowID
        binding = SXXWThemeBinding(theme)
        super.init(style: .insetGrouped)
        locateInitialRow()
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("Use init(sections:emptyText:initialScrollRowID:theme:)") }

    private static func validate(_ sections: [SXXWTableSection]) {
        var sectionIDs = Set<String>(), rowIDs = Set<String>()
        for section in sections {
            precondition(sectionIDs.insert(section.id).inserted, "Duplicate table section ID: \(section.id)")
            for row in section.rows {
                precondition(rowIDs.insert(row.id).inserted, "Duplicate table row ID: \(row.id)")
            }
        }
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        SXXWSystemElements.applyListPage(to: self)
        SXXWSystemElements.configureGroupedList(tableView)
        tableView.isUserInteractionEnabled = isEnabled
        tableView.register(TableRowCell.self, forCellReuseIdentifier: TableRowCell.reuseID)
        tableView.register(TableCaptionView.self, forHeaderFooterViewReuseIdentifier: TableCaptionView.reuseID)
        binding.attach(to: tableView, externalSource: { [weak self] in
            guard let self else { return nil }
            if self.parent == nil, let presenter = self.presentingViewController { return presenter.viewIfLoaded }
            return self.viewIfLoaded?.superview == nil ? self.parent?.viewIfLoaded : nil
        }) { [weak self] in self?.refreshTheme() }
        updateEmptyState()
        refreshTheme()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        binding.updateSource()
    }

    public override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        binding.updateSource()
    }

    private func locateInitialRow() {
        guard let id = pendingScrollRowID else { return }
        pendingScrollPath = nil
        for (index, section) in sections.enumerated() {
            if let row = section.rows.firstIndex(where: { $0.id == id }) {
                pendingScrollPath = IndexPath(row: row, section: index)
                break
            }
        }
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let path = pendingScrollPath, tableView.window != nil, tableView.bounds.height > 0 else { return }
        pendingScrollRowID = nil
        pendingScrollPath = nil
        tableView.scrollToRow(at: path, at: .middle, animated: false)
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        refreshTheme()
    }

    public func setTheme(_ theme: SXXWUIKitTheme) { binding.setOverride(theme) }
    public func inheritTheme() { binding.setOverride(nil) }
    public func stopObservingTheme() { binding.stop() }

    public func update(sections: [SXXWTableSection]) {
        update(sections: sections, emptyText: emptyText)
    }

    public func update(sections: [SXXWTableSection], emptyText: String?) {
        let previous = self.sections
        let changed = previous != sections
        guard changed || self.emptyText != emptyText else { return }
        if changed { Self.validate(sections) }
        let sameLayout = previous.elementsEqual(sections) { old, new in
            old.id == new.id && old.header == new.header && old.footer == new.footer &&
                old.rows.elementsEqual(new.rows) { $0.id == $1.id }
        }
        self.sections = sections
        self.emptyText = emptyText
        if changed { locateInitialRow() }
        guard isViewLoaded else { return }
        updateEmptyState()
        guard changed else { return }
        if sameLayout { refreshVisibleRows(remeasure: true) }
        else if !updateDisclosure(from: previous) {
            rowRevision &+= 1
            tableView.reloadData()
        }
    }

    /// Keep the disclosure cell and its scroll position when just one group opens or closes.
    private func updateDisclosure(from previous: [SXXWTableSection]) -> Bool {
        guard previous.count == sections.count, tableView.window != nil,
              let index = sections.indices.first(where: { previous[$0] != sections[$0] }),
              let expanded = sections[index].rows.first?.disclosure?.isExpanded else { return false }
        let old = previous[index], new = sections[index]
        guard old.id == new.id, old.header == new.header, old.footer == new.footer,
              old.rows.first?.id == new.rows.first?.id, old.rows.first?.disclosure?.isExpanded == !expanded,
              (expanded ? old : new).rows.count == 1,
              sections.indices.dropFirst(index + 1).allSatisfy({ previous[$0] == sections[$0] }),
              tableView.numberOfSections == previous.count,
              tableView.numberOfRows(inSection: index) == old.rows.count else { return false }
        let paths = (expanded ? new : old).rows.indices.dropFirst().map { IndexPath(row: $0, section: index) }
        let disclosure = IndexPath(row: 0, section: index)
        rowRevision &+= 1
        if let cell = tableView.cellForRow(at: disclosure) as? TableRowCell { configure(cell, at: disclosure) }
        UIView.performWithoutAnimation {
            if expanded { tableView.insertRows(at: paths, with: .none) }
            else { tableView.deleteRows(at: paths, with: .none) }
        }
        return true
    }

    private func updateEmptyState() {
        emptyLabel.text = emptyText
        let isEmpty = sections.allSatisfy { $0.rows.isEmpty }
        tableView.backgroundView = isEmpty && emptyText?.isEmpty == false ? emptyLabel : nil
    }

    private func refreshTheme() {
        guard isViewLoaded else { return }
        let style = theme.preferredUserInterfaceStyle
        if overrideUserInterfaceStyle != style { overrideUserInterfaceStyle = style }
        let resolved = theme.resolve(for: traitCollection)
        tableView.backgroundColor = resolved.color(.backgroundPage)
        tableView.separatorColor = resolved.color(.borderPrimary)
        tableView.tintColor = resolved.color(.brandDefault)
        emptyLabel.font = resolved.font(.bodyMedium)
        emptyLabel.textColor = resolved.componentColor(.emptyForeground)
        let previous = lastTheme
        lastTheme = resolved
        for section in sections.indices {
            (tableView.headerView(forSection: section) as? TableCaptionView)?.apply(resolved, isHeader: true)
            (tableView.footerView(forSection: section) as? TableCaptionView)?.apply(resolved, isHeader: false)
        }
        // A palette-only update shouldn't disturb estimated heights or scroll position.
        let remeasure = previous.map {
            $0.configuration.fontFamily != resolved.configuration.fontFamily ||
                $0.traits.preferredContentSizeCategory != resolved.traits.preferredContentSizeCategory ||
                $0.configuration.overrides(for: $0.appearance).scalars !=
                    resolved.configuration.overrides(for: resolved.appearance).scalars
        } ?? false
        refreshVisibleRows(remeasure: remeasure)
    }

    private func refreshVisibleRows(remeasure: Bool = false) {
        rowRevision &+= 1
        for case let cell as TableRowCell in tableView.visibleCells {
            guard let path = tableView.indexPath(for: cell) else { continue }
            configure(cell, at: path)
        }
        if remeasure && !tableView.visibleCells.isEmpty {
            UIView.performWithoutAnimation { tableView.performBatchUpdates(nil) }
        }
    }

    // An empty data-source title still makes UIKit reserve a default caption view.
    private func captionText(_ key: KeyPath<SXXWTableSection, String?>, in section: Int) -> String? {
        let group = sections[section]
        guard !group.rows.isEmpty, let text = group[keyPath: key], !text.isEmpty else { return nil }
        return text
    }

    private func caption(_ text: String?, isHeader: Bool) -> UIView? {
        guard let text,
              let view = tableView.dequeueReusableHeaderFooterView(
                withIdentifier: TableCaptionView.reuseID) as? TableCaptionView else { return nil }
        view.caption.text = text
        view.apply(lastTheme ?? theme.resolve(for: traitCollection), isHeader: isHeader)
        return view
    }

    public override func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    public override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    // Keep empty sections addressable. A zero estimate can restore UIKit's
    // grouped spacing, so use the same negligible height for sizing and estimates.
    private func sectionHeight(at section: Int, defaultHeight: CGFloat) -> CGFloat {
        sections[section].rows.isEmpty ? .leastNormalMagnitude : defaultHeight
    }

    public override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        sectionHeight(at: section, defaultHeight: tableView.sectionHeaderHeight)
    }

    public override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        sectionHeight(at: section, defaultHeight: tableView.sectionFooterHeight)
    }

    public override func tableView(_ tableView: UITableView, estimatedHeightForHeaderInSection section: Int) -> CGFloat {
        sectionHeight(at: section, defaultHeight: tableView.estimatedSectionHeaderHeight)
    }

    public override func tableView(_ tableView: UITableView, estimatedHeightForFooterInSection section: Int) -> CGFloat {
        sectionHeight(at: section, defaultHeight: tableView.estimatedSectionFooterHeight)
    }

    public override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        captionText(\.header, in: section)
    }

    public override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        captionText(\.footer, in: section)
    }

    public override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        caption(self.tableView(tableView, titleForHeaderInSection: section), isHeader: true)
    }

    public override func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        caption(self.tableView(tableView, titleForFooterInSection: section), isHeader: false)
    }

    public override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TableRowCell.reuseID, for: indexPath) as! TableRowCell
        configure(cell, at: indexPath)
        cell.onToggle = { [weak self] cell, requested in self?.toggle(cell, requested: requested) }
        return cell
    }

    private func configure(_ cell: TableRowCell, at path: IndexPath) {
        cell.configuredRevision = rowRevision
        cell.configure(sections[path.section].rows[path.row], enabled: isEnabled,
                       theme: lastTheme ?? theme.resolve(for: traitCollection))
    }

    public override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell,
                                   forRowAt indexPath: IndexPath) {
        // UIKit can prepare a row before an update, outside visibleCells.
        guard let cell = cell as? TableRowCell, cell.configuredRevision != rowRevision else { return }
        configure(cell, at: indexPath)
    }

    private func toggle(_ cell: TableRowCell, requested: Bool) {
        guard let path = tableView.indexPath(for: cell) else { return }
        let row = sections[path.section].rows[path.row]
        guard case let .toggle(current) = row.accessory, row.id == cell.accessibilityIdentifier else { return }
        if isEnabled && row.isEnabled && current != requested {
            onAction?(.toggle(id: row.id, isOn: requested))
        }
        // The callback can synchronously replace, move or remove this row.
        if let currentPath = tableView.indexPath(for: cell) { configure(cell, at: currentPath) }
    }

    public override func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        let row = sections[indexPath.section].rows[indexPath.row]
        return isEnabled && row.isEnabled && row.isSelectable ? indexPath : nil
    }

    public override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        guard self.tableView(tableView, willSelectRowAt: indexPath) != nil else { return }
        onAction?(.select(id: sections[indexPath.section].rows[indexPath.row].id))
    }
}
#endif
