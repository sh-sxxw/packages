#if os(iOS)
import UIKit
import XCTest
import SXXWElementsUIKit

final class TableViewControllerTests: XCTestCase {
    @MainActor private func mount(_ page: SXXWTableViewController, theme: SXXWUIKitTheme? = nil) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        window.sxxwTheme = theme
        window.rootViewController = page
        window.isHidden = false
        window.layoutIfNeeded()
        page.tableView.layoutIfNeeded()
        return window
    }

    @MainActor private func labels(in view: UIView?) -> [UILabel] {
        guard let view else { return [] }
        if let label = view as? UILabel { return [label] }
        return view.subviews.flatMap { labels(in: $0) }
    }

    // SwiftPM's logic-test runner has no UIApplication to dispatch sendActions.
    // Exercise the actual registered target here and the native tap in ElementsCatalog.
    @MainActor private func sendValueChanged(_ control: UISwitch) throws {
        let target = try XCTUnwrap(control.allTargets.compactMap { $0.base as? UITableViewCell }.first)
        let selectors = try XCTUnwrap(control.actions(forTarget: target, forControlEvent: .valueChanged))
        XCTAssertEqual(selectors.count, 1)
        for selector in selectors { target.perform(NSSelectorFromString(selector), with: control) }
    }

    @MainActor func testGroupedChoiceFiltersHiddenAndDisabledActionsAndPreservesSelection() throws {
        let groups = [
            SXXWChoiceGroup(id: "basic", header: "Frequency", items: [
                .init(id: "daily", title: "Daily", subtitle: "Once a day")
            ]),
            SXXWChoiceGroup(id: "more", footer: "Preview only", items: [
                .init(id: "weekly", title: "Weekly"),
                .init(id: "monthly", title: "Monthly", isEnabled: false)
            ], disclosureTitle: "More options")
        ]
        let closed = SXXWGroupedChoice(groups: groups, selection: "weekly", expandedGroupIDs: [])
        XCTAssertEqual(closed.sections.map { $0.rows.map(\.id) }, [["daily"], ["more"]])
        XCTAssertEqual(closed.sections[0].header, "Frequency")
        XCTAssertEqual(closed.sections[0].rows[0].accessory, .none)
        XCTAssertEqual(closed.action(for: .select(id: "daily")), .select(id: "daily"))
        XCTAssertEqual(closed.action(for: .select(id: "more")), .setExpanded(id: "more", isExpanded: true))
        XCTAssertNil(closed.action(for: .select(id: "weekly")))
        XCTAssertNil(closed.action(for: .select(id: "unknown")))
        XCTAssertNil(closed.action(for: .toggle(id: "more", isOn: true)))

        let open = SXXWGroupedChoice(groups: groups, selection: "weekly", expandedGroupIDs: ["more"])
        XCTAssertEqual(open.sections[1].rows.map(\.id), ["more", "weekly", "monthly"])
        XCTAssertEqual(open.sections[1].footer, "Preview only")
        XCTAssertEqual(open.sections[1].rows[1].accessory, .checkmark)
        XCTAssertEqual(open.action(for: .select(id: "weekly")), .select(id: "weekly"))
        XCTAssertNil(open.action(for: .select(id: "monthly")))
        XCTAssertEqual(open.action(for: .select(id: "more")), .setExpanded(id: "more", isExpanded: false))
        let missing = SXXWGroupedChoice(groups: groups, selection: "unknown", expandedGroupIDs: ["more"])
        XCTAssertFalse(missing.sections.flatMap(\.rows).contains { $0.accessory == .checkmark })
        let empty = SXXWGroupedChoice(groups: [.init(id: "empty", items: [], disclosureTitle: "Show more")],
                                      selection: nil, expandedGroupIDs: [])
        XCTAssertTrue(empty.sections[0].rows.isEmpty)
        XCTAssertNil(empty.action(for: .select(id: "empty")))
    }

    @MainActor func testGroupedChoiceRestoresDisclosureAndClearsItWhenReusingARow() throws {
        func choice(expanded: Bool) -> SXXWGroupedChoice {
            let group = SXXWChoiceGroup(id: "more", items: [
                .init(id: "weekly", title: "Weekly", subtitle: "Every Friday"),
                .init(id: "monthly", title: "Monthly", isEnabled: false)
            ], disclosureTitle: "More options", disclosureAccessibilityValue: expanded ? "Expanded" : "Collapsed")
            return SXXWGroupedChoice(groups: [group], selection: "weekly", expandedGroupIDs: expanded ? ["more"] : [])
        }
        let closed = choice(expanded: false)
        let open = choice(expanded: true)
        let page = SXXWTableViewController(sections: closed.sections)
        let theme = SXXWUIKitTheme()
        let window = mount(page, theme: theme)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let top = IndexPath(row: 0, section: 0)
        let disclosure = try XCTUnwrap(table.cellForRow(at: top))
        XCTAssertEqual(disclosure.accessibilityIdentifier, "more")
        XCTAssertTrue(disclosure.accessibilityTraits.contains(.button))
        XCTAssertFalse(disclosure.accessibilityTraits.contains(.selected))
        XCTAssertTrue(disclosure.accessoryView is UIImageView)
        if #available(iOS 18, *) {
            XCTAssertEqual(disclosure.accessibilityExpandedStatus, .collapsed)
            XCTAssertNil(disclosure.accessibilityValue)
        } else {
            XCTAssertEqual(disclosure.accessibilityValue, "Collapsed")
        }
        var requests: [SXXWTableAction] = []
        page.onAction = { requests.append($0) }
        table.delegate?.tableView?(table, didSelectRowAt: top)
        XCTAssertEqual(requests, [.select(id: "more")])
        XCTAssertEqual(table.numberOfRows(inSection: 0), 1)
        page.update(sections: open.sections)
        table.layoutIfNeeded()
        let expanded = try XCTUnwrap(table.cellForRow(at: top))
        XCTAssertTrue(disclosure === expanded)
        let option = try XCTUnwrap(table.cellForRow(at: IndexPath(row: 1, section: 0)))
        XCTAssertEqual(option.accessibilityLabel, "Weekly, Every Friday")
        XCTAssertTrue(option.accessibilityTraits.contains(.selected))
        XCTAssertEqual(option.accessoryType, .checkmark)
        let disabled = IndexPath(row: 2, section: 0)
        XCTAssertTrue(try XCTUnwrap(table.cellForRow(at: disabled)).accessibilityTraits.contains(.notEnabled))
        table.delegate?.tableView?(table, didSelectRowAt: disabled)
        try theme.controller.setMode(.dark)
        table.layoutIfNeeded()
        if #available(iOS 18, *) {
            XCTAssertEqual(expanded.accessibilityExpandedStatus, .expanded)
            XCTAssertNil(expanded.accessibilityValue)
        } else {
            XCTAssertEqual(expanded.accessibilityValue, "Expanded")
        }
        let arrow = try XCTUnwrap(expanded.accessoryView as? UIImageView)
        XCTAssertFalse(arrow.isAccessibilityElement)
        XCTAssertEqual(arrow.tintColor, theme.resolve(for: table.traitCollection).color(.contentSecondary))
        XCTAssertEqual(expanded.backgroundColor, theme.resolve(for: table.traitCollection).color(.backgroundCard))
        XCTAssertEqual(requests, [.select(id: "more")])

        // Matching section/row IDs update the same visible cell in place.
        var rows = open.sections[0].rows
        rows[0] = .init(id: "more", title: "Current", accessory: .checkmark)
        page.update(sections: [.init(id: "more", rows: rows)])
        table.layoutIfNeeded()
        XCTAssertTrue(table.cellForRow(at: top) === expanded)
        XCTAssertEqual(expanded.accessoryType, .checkmark)
        XCTAssertTrue(expanded.accessibilityTraits.contains(.selected))
        XCTAssertNil(expanded.accessoryView)
        XCTAssertNil(expanded.accessibilityValue)
        if #available(iOS 18, *) { XCTAssertEqual(expanded.accessibilityExpandedStatus, .unsupported) }
        page.update(sections: open.sections)
        table.layoutIfNeeded()
        XCTAssertTrue(table.cellForRow(at: top) === expanded)
        XCTAssertEqual(expanded.accessoryType, .none)
        XCTAssertTrue(expanded.accessoryView is UIImageView)
        XCTAssertFalse(expanded.accessibilityTraits.contains(.selected))
        if #available(iOS 18, *) { XCTAssertEqual(expanded.accessibilityExpandedStatus, .expanded) }
        page.update(sections: closed.sections)
        table.layoutIfNeeded()
        XCTAssertTrue(table.cellForRow(at: top) === disclosure)
        XCTAssertEqual(table.numberOfRows(inSection: 0), 1)
        if #available(iOS 18, *) { XCTAssertEqual(disclosure.accessibilityExpandedStatus, .collapsed) }
        XCTAssertEqual(requests, [.select(id: "more")])
    }

    @MainActor func testSectionTitlesRemainReadableWithoutDuplicateCaptions() throws {
        let page = SXXWTableViewController()
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let source = try XCTUnwrap(table.dataSource)
        let row = SXXWTableRow(id: "choice", title: "Choice")
        for group in [
            SXXWTableSection(id: "group", header: "Options", footer: "More information", rows: [row]),
            SXXWTableSection(id: "group", header: "Updated", footer: "Updated explanation", rows: [row]),
            SXXWTableSection(id: "group", header: "Hidden", footer: "Hidden", rows: []),
            SXXWTableSection(id: "group", rows: [row])
        ] {
            page.update(sections: [group])
            table.layoutIfNeeded()
            let header = group.rows.isEmpty ? nil : group.header
            let footer = group.rows.isEmpty ? nil : group.footer
            XCTAssertEqual(page.tableView(table, titleForHeaderInSection: 0), header)
            XCTAssertEqual(page.tableView(table, titleForFooterInSection: 0), footer)
            XCTAssertEqual(source.tableView?(table, titleForHeaderInSection: 0), header)
            XCTAssertEqual(source.tableView?(table, titleForFooterInSection: 0), footer)
            let headerView = table.headerView(forSection: 0)
            let footerView = table.footerView(forSection: 0)
            XCTAssertEqual(headerView?.textLabel?.text, header)
            XCTAssertEqual(footerView?.textLabel?.text, footer)
            XCTAssertEqual(labels(in: headerView).compactMap(\.text), [header].compactMap { $0 })
            XCTAssertEqual(labels(in: footerView).compactMap(\.text), [footer].compactMap { $0 })
        }
    }

    @MainActor func testEmptySectionCaptionsUseTheSameSpacingAsNil() throws {
        func sections(_ header: String?, _ footer: String?) -> [SXXWTableSection] {
            ["first", "second"].map { id in
                .init(id: id, header: header, footer: footer, rows: [.init(id: id, title: "Choice")])
            }
        }

        let page = SXXWTableViewController(sections: sections("", ""))
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let source = try XCTUnwrap(table.dataSource)
        func gap() -> CGFloat {
            table.layoutIfNeeded()
            let first = table.rectForRow(at: IndexPath(row: 0, section: 0))
            let second = table.rectForRow(at: IndexPath(row: 0, section: 1))
            return second.minY - first.maxY
        }

        let initialGap = gap()
        page.update(sections: sections(nil, nil))
        let defaultGap = gap()
        XCTAssertEqual(initialGap, defaultGap, accuracy: 0.5)

        page.update(sections: sections("Options", ""))
        table.layoutIfNeeded()
        XCTAssertEqual(table.headerView(forSection: 1)?.textLabel?.text, "Options")
        XCTAssertNil(table.footerView(forSection: 0))
        page.update(sections: sections("", "Details"))
        table.layoutIfNeeded()
        XCTAssertNil(table.headerView(forSection: 1))
        XCTAssertEqual(table.footerView(forSection: 0)?.textLabel?.text, "Details")

        let emptyCaptions: [(String?, String?)] = [("", nil), (nil, ""), ("", "")]
        for (header, footer) in emptyCaptions {
            page.update(sections: sections(header, footer))
            XCTAssertEqual(gap(), defaultGap, accuracy: 0.5)
            XCTAssertEqual(page.sections[1].header, header)
            XCTAssertEqual(page.sections[0].footer, footer)
            XCTAssertNil(source.tableView?(table, titleForHeaderInSection: 1))
            XCTAssertNil(source.tableView?(table, titleForFooterInSection: 0))
            XCTAssertNil(table.headerView(forSection: 1))
            XCTAssertNil(table.footerView(forSection: 0))
        }
    }

    @MainActor func testRowlessSectionsKeepTheirIndicesWithoutAddingSpace() throws {
        let first = SXXWTableSection(id: "first", rows: [.init(id: "a", title: "A")])
        let last = SXXWTableSection(id: "last", rows: [.init(id: "b", title: "B")])
        let sections: [SXXWTableSection] = [
            .init(id: "leading", header: "Hidden", rows: []), first,
            .init(id: "middle", header: "Hidden", footer: "Hidden", rows: []),
            .init(id: "another", rows: []), last, .init(id: "trailing", footer: "Hidden", rows: [])
        ]
        let page = SXXWTableViewController(sections: sections)
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let firstRow = table.rectForRow(at: IndexPath(row: 0, section: 1))
        let lastRow = table.rectForRow(at: IndexPath(row: 0, section: 4))
        let height = table.contentSize.height
        XCTAssertEqual(page.sections, sections)
        XCTAssertEqual(table.numberOfSections, sections.count)
        for index in [0, 2, 3, 5] {
            XCTAssertEqual(table.numberOfRows(inSection: index), 0)
            XCTAssertEqual(table.rect(forSection: index).height, 0, accuracy: 0.5)
            XCTAssertNil(table.headerView(forSection: index))
            XCTAssertNil(table.footerView(forSection: index))
        }

        page.update(sections: [first, last])
        table.layoutIfNeeded()
        XCTAssertEqual(firstRow.minY, table.rectForRow(at: IndexPath(row: 0, section: 0)).minY, accuracy: 0.5)
        XCTAssertEqual(lastRow.minY, table.rectForRow(at: IndexPath(row: 0, section: 1)).minY, accuracy: 0.5)
        XCTAssertEqual(height, table.contentSize.height, accuracy: 0.5)
    }

    @MainActor func testRowlessSectionBelowTheFoldCollapsesWhenScrolledIntoView() throws {
        let rows = (0..<40).map { SXXWTableRow(id: "row-\($0)", title: "Row \($0)") }
        let page = SXXWTableViewController(sections: [
            .init(id: "items", rows: rows),
            .init(id: "filtered", header: "Filtered", footer: "Hidden", rows: []),
            .init(id: "end", rows: [.init(id: "last", title: "Last")])
        ])
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let last = IndexPath(row: 0, section: 2)
        XCTAssertNil(table.cellForRow(at: last))
        let header = try XCTUnwrap(table.delegate?.tableView?(table, estimatedHeightForHeaderInSection: 1))
        let footer = try XCTUnwrap(table.delegate?.tableView?(table, estimatedHeightForFooterInSection: 1))
        XCTAssertEqual(header + footer, 0, accuracy: 0.5)
        table.scrollToRow(at: last, at: .bottom, animated: false)
        table.layoutIfNeeded()
        XCTAssertEqual(table.rect(forSection: 1).height, 0, accuracy: 0.5)
        XCTAssertEqual(table.cellForRow(at: last)?.accessibilityIdentifier, "last")
    }

    @MainActor func testEmptyChoiceGroupRestoresCaptionsAndActionsWhenRefilled() throws {
        func choices(_ items: [SXXWChoiceItem]) -> SXXWGroupedChoice {
            SXXWGroupedChoice(groups: [
                .init(id: "more", header: "More", footer: "Details", items: items, disclosureTitle: "Show"),
                .init(id: "main", items: [.init(id: "checked", title: "Selected")])
            ], selection: "checked", expandedGroupIDs: ["more"])
        }

        let full = choices([.init(id: "extra", title: "Extra")])
        let empty = choices([])
        let page = SXXWTableViewController(sections: full.sections, emptyText: "No results")
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        var actions: [SXXWTableAction] = []
        page.onAction = { actions.append($0) }
        page.update(sections: empty.sections)
        table.layoutIfNeeded()
        XCTAssertEqual(table.rect(forSection: 0).height, 0, accuracy: 0.5)
        XCTAssertNil(table.backgroundView)
        let checked = IndexPath(row: 0, section: 1)
        XCTAssertEqual(table.cellForRow(at: checked)?.accessoryType, .checkmark)
        page.tableView(table, didSelectRowAt: checked)
        XCTAssertEqual(actions, [.select(id: "checked")])

        page.update(sections: [empty.sections[0]])
        table.layoutIfNeeded()
        XCTAssertEqual((table.backgroundView as? UILabel)?.text, "No results")
        page.update(sections: full.sections)
        table.layoutIfNeeded()
        XCTAssertNil(table.backgroundView)
        XCTAssertEqual(table.headerView(forSection: 0)?.textLabel?.text, "More")
        XCTAssertEqual(table.footerView(forSection: 0)?.textLabel?.text, "Details")
        XCTAssertEqual(table.numberOfRows(inSection: 0), 2)
        page.tableView(table, didSelectRowAt: IndexPath(row: 1, section: 0))
        XCTAssertEqual(actions, [.select(id: "checked"), .select(id: "extra")])
    }

    @MainActor func testLargeThemeAllowsWrappedSectionCaptionsAndVerticalPadding() throws {
        let overrides = try SXXWThemeOverrides(scalars: [
            "typography.labelLarge.size": 22, "typography.bodySmall.size": 22
        ])
        let theme = SXXWUIKitTheme(configuration: .init(mode: .light, light: overrides))
        let header = "选择适合自己的提醒频率，随时调整接收摘要的时间。修改只在本机生效，其他设备仍使用原来的设置。"
        let footer = "修改提醒频率后，下一次发送摘要时会使用新的设置。已经发送的摘要不会重复发送。"
        let page = SXXWTableViewController()
        let window = mount(page, theme: theme)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        // Supply data after mounting so the initial change of theme cannot mask a bad first measurement.
        page.update(sections: [
            .init(id: "frequency", header: header, footer: footer, rows: [.init(id: "daily", title: "每日摘要")])
        ])
        table.layoutIfNeeded()
        let resolved = theme.resolve(for: table.traitCollection)
        let captions = [(table.headerView(forSection: 0), header, resolved.font(.labelLarge)),
                        (table.footerView(forSection: 0), footer, resolved.font(.bodySmall))]
        for (view, text, font) in captions {
            let caption = try XCTUnwrap(view, text)
            caption.layoutIfNeeded()
            let rendered = labels(in: caption).filter { $0.text?.isEmpty == false }
            XCTAssertEqual(rendered.compactMap(\.text), [text], "A system caption must not overlap the themed label")
            let label = try XCTUnwrap(rendered.first, text)
            let frame = label.convert(label.bounds, to: caption)
            XCTAssertEqual(label.font, font)
            XCTAssertEqual(label.textColor, resolved.color(.contentSecondary))
            XCTAssertEqual(label.accessibilityTraits.contains(.header), text == header)
            XCTAssertGreaterThan(frame.width, 0)
            // Measure all lines independently of the rendered label's line limit and height.
            let reference = UILabel()
            reference.font = font
            reference.text = text
            reference.numberOfLines = 0
            let height = reference.sizeThatFits(.init(width: frame.width, height: .greatestFiniteMagnitude)).height
            XCTAssertGreaterThan(height, font.lineHeight)
            XCTAssertGreaterThanOrEqual(frame.height + 0.5, height, text)
            XCTAssertGreaterThanOrEqual(frame.minY, 4, text)
            XCTAssertGreaterThanOrEqual(caption.bounds.maxY - frame.maxY, 4, text)
        }
    }

    @MainActor func testGroupedContentWrapsAndReturnsToAnUpdatedEmptyState() throws {
        let page = SXXWTableViewController(emptyText: "No results")
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        XCTAssertEqual(table.style, .insetGrouped)
        XCTAssertEqual(table.rowHeight, UITableView.automaticDimension)
        XCTAssertTrue(labels(in: table.backgroundView).contains { $0.text == "No results" })

        let title = String(repeating: "A localized setting with a long title ", count: 4)
        let general = SXXWTableSection(id: "general", header: "General", footer: "More information", rows: [
            .init(id: "short", title: "Compact", accessory: .checkmark),
            .init(id: "long", title: title, subtitle: "Details", value: "Today", accessory: .disclosure)
        ])
        let other = SXXWTableSection(id: "other", rows: [.init(id: "remove", title: "Remove", isDestructive: true)])
        page.update(sections: [general, other], emptyText: "No results")
        table.layoutIfNeeded()
        XCTAssertTrue(table.backgroundView?.isHidden ?? true)
        XCTAssertEqual(table.numberOfSections, 2)
        XCTAssertEqual(table.numberOfRows(inSection: 0), 2)
        let header = try XCTUnwrap(table.headerView(forSection: 0))
        let footer = try XCTUnwrap(table.footerView(forSection: 0))
        XCTAssertEqual(labels(in: header).compactMap(\.text), ["General"])
        XCTAssertEqual(labels(in: footer).compactMap(\.text), ["More information"])
        let short = try XCTUnwrap(table.cellForRow(at: IndexPath(row: 0, section: 0)))
        let long = try XCTUnwrap(table.cellForRow(at: IndexPath(row: 1, section: 0)))
        XCTAssertEqual(short.accessoryType, .checkmark)
        XCTAssertEqual(long.accessoryType, .disclosureIndicator)
        XCTAssertGreaterThan(long.bounds.height, short.bounds.height)
        let texts = labels(in: long.contentView).compactMap(\.text)
        XCTAssertTrue([title, "Details", "Today"].allSatisfy(texts.contains))

        page.update(sections: [], emptyText: "Try another search")
        table.layoutIfNeeded()
        XCTAssertTrue(table.visibleCells.isEmpty)
        XCTAssertTrue(labels(in: table.backgroundView).contains { $0.text == "Try another search" })
    }

    @MainActor func testControlledActionsIgnoreDisabledRowsAndProgrammaticUpdates() throws {
        let rows: [SXXWTableRow] = [
            .init(id: "open", title: "Open", accessory: .disclosure),
            .init(id: "alerts", title: "Alerts", accessory: .toggle(false)),
            .init(id: "unavailable", title: "Unavailable", isEnabled: false),
            .init(id: "locked", title: "Locked", accessory: .toggle(true), isEnabled: false)
        ]
        let section = SXXWTableSection(id: "settings", rows: rows)
        let page = SXXWTableViewController(sections: [section])
        var actions: [SXXWTableAction] = []
        page.onAction = { actions.append($0) }
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        func toggle(_ row: Int) throws -> UISwitch {
            try XCTUnwrap(table.cellForRow(at: IndexPath(row: row, section: 0))?.accessoryView as? UISwitch)
        }
        for row in [0, 2, 3] {
            table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: row, section: 0))
        }
        let locked = try toggle(3)
        XCTAssertFalse(locked.isEnabled)
        try sendValueChanged(locked)
        XCTAssertEqual(actions, [.select(id: "open")])

        let alerts = try toggle(1)
        XCTAssertFalse(alerts.isOn)
        alerts.setOn(true, animated: false)
        try sendValueChanged(alerts)
        XCTAssertEqual(actions, [.select(id: "open"), .toggle(id: "alerts", isOn: true)])
        XCTAssertEqual(page.sections, [section])
        XCTAssertFalse(alerts.isOn, "Only the host can commit the proposed value")

        // Commit the change while moving the switch to a different index path.
        page.update(sections: [.init(id: section.id, rows: [
            .init(id: "alerts", title: "Alerts", accessory: .toggle(true)), rows[0]
        ])])
        table.layoutIfNeeded()
        let moved = try toggle(0)
        XCTAssertTrue(moved.isOn)
        let open = try XCTUnwrap(table.cellForRow(at: IndexPath(row: 1, section: 0)))
        XCTAssertEqual(open.accessibilityIdentifier, "open")
        XCTAssertNil(open.accessoryView)
        XCTAssertEqual(open.accessoryType, .disclosureIndicator)
        XCTAssertEqual(actions.count, 2)
        moved.setOn(false, animated: false)
        try sendValueChanged(moved)
        XCTAssertEqual(Array(actions.dropFirst(2)), [.toggle(id: "alerts", isOn: false)])
    }

    @MainActor func testThemeInheritanceAndOverridePreserveScrolledCellAndSwitch() throws {
        let app = SXXWUIKitTheme()
        let palette = try SXXWThemeOverrides.empty
            .withColor(.backgroundPage, SXXWColor(hex: "#183046"))
            .withColor(.backgroundCard, SXXWColor(hex: "#345873"))
            .withColor(.brandDefault, SXXWColor(hex: "#12A882"))
        let alternate = SXXWThemeConfiguration(light: palette, dark: palette)
        let rows = (0..<80).map { SXXWTableRow(id: "id-\($0)", title: "Item \($0)", accessory: .toggle(true)) }
        let page = SXXWTableViewController(sections: [.init(id: "items", rows: rows)])
        page.loadViewIfNeeded()
        XCTAssertFalse(page.theme === app)
        var actions: [SXXWTableAction] = []
        page.onAction = { actions.append($0) }
        let window = mount(page, theme: app)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let path = IndexPath(row: 40, section: 0)
        table.scrollToRow(at: path, at: .middle, animated: false)
        table.layoutIfNeeded()
        let offset = table.contentOffset.y
        XCTAssertGreaterThan(offset, 0)
        let cell = try XCTUnwrap(table.cellForRow(at: path))
        let toggle = try XCTUnwrap(cell.accessoryView as? UISwitch)
        func check(_ theme: SXXWUIKitTheme) {
            table.layoutIfNeeded()
            let traits = cell.traitCollection
            let resolved = theme.resolve(for: traits)
            XCTAssertTrue(page.theme === theme)
            XCTAssertTrue(table.cellForRow(at: path) === cell && cell.accessoryView === toggle)
            XCTAssertEqual(cell.accessibilityIdentifier, "id-40")
            XCTAssertEqual(table.contentOffset.y, offset, accuracy: 0.5)
            XCTAssertEqual(table.backgroundColor?.resolvedColor(with: traits), resolved.color(.backgroundPage))
            XCTAssertEqual(cell.backgroundColor?.resolvedColor(with: traits), resolved.color(.backgroundCard))
            XCTAssertEqual(toggle.onTintColor?.resolvedColor(with: traits), resolved.componentColor(.switchOnTrack))
            XCTAssertTrue(toggle.isOn)
            XCTAssertTrue(actions.isEmpty)
        }
        check(app)
        try app.controller.update(alternate)
        check(app)
        page.setTheme(app)
        let replacement = SXXWUIKitTheme()
        window.sxxwTheme = replacement
        check(app)
        page.inheritTheme()
        check(replacement)
        try app.controller.setMode(.dark)
        check(replacement)
        toggle.setOn(false, animated: false)
        try sendValueChanged(toggle)
        XCTAssertEqual(actions, [.toggle(id: "id-40", isOn: false)])
    }

    @MainActor func testThemeResizesVisibleRowsWithoutRecreatingTheSwitch() throws {
        let root = SXXWUIKitTheme()
        let row = SXXWTableRow(id: "updates", title: "Updates", subtitle: "Daily", accessory: .toggle(true))
        let page = SXXWTableViewController(sections: [.init(id: "group", rows: [row])])
        let window = mount(page, theme: root)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let path = IndexPath(row: 0, section: 0)
        let cell = try XCTUnwrap(table.cellForRow(at: path))
        let control = try XCTUnwrap(cell.accessoryView as? UISwitch)
        let originalHeight = cell.bounds.height
        let title = try XCTUnwrap(labels(in: cell.contentView).first { $0.text == row.title })
        let overrides = try SXXWThemeOverrides(scalars: [
            "control.height": 108, "typography.bodyLarge.size": 25, "spacing.s16": 22
        ]).withColor(.contentPrimary, SXXWColor(hex: "#762520"))
        try root.controller.update(.init(mode: .light, light: overrides, fontFamily: "Georgia"))
        table.layoutIfNeeded()
        let resolved = root.resolve(for: table.traitCollection)
        XCTAssertTrue(table.cellForRow(at: path) === cell)
        XCTAssertTrue(cell.accessoryView === control && control.isOn)
        XCTAssertEqual(title.font, resolved.font(.bodyLarge))
        XCTAssertEqual(title.textColor, resolved.color(.contentPrimary))
        XCTAssertGreaterThan(cell.bounds.height, originalHeight)
        XCTAssertGreaterThanOrEqual(cell.bounds.height, 108)
        XCTAssertEqual(cell.contentView.directionalLayoutMargins.leading, 22)
    }

    @MainActor func testSwitchCanBeConfirmedOrRemovedInsideCallback() throws {
        func sections(_ on: Bool) -> [SXXWTableSection] {
            [.init(id: "group", rows: [.init(id: "notify", title: "Notify", accessory: .toggle(on))])]
        }
        let page = SXXWTableViewController(sections: sections(false), emptyText: "No settings")
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let path = IndexPath(row: 0, section: 0)
        let control = try XCTUnwrap(table.cellForRow(at: path)?.accessoryView as? UISwitch)
        XCTAssertEqual(control.accessibilityLabel, "Notify")
        var actions: [SXXWTableAction] = []
        page.onAction = { [weak page] action in
            actions.append(action)
            guard case let .toggle(_, on) = action else { return }
            page?.update(sections: on ? sections(true) : [])
        }
        table.delegate?.tableView?(table, didSelectRowAt: path)
        try sendValueChanged(control)
        XCTAssertTrue(actions.isEmpty)
        control.setOn(true, animated: false)
        try sendValueChanged(control)
        XCTAssertTrue(table.cellForRow(at: path)?.accessoryView === control)
        XCTAssertTrue(control.isOn)
        page.isEnabled = false
        XCTAssertFalse(control.isEnabled)
        control.setOn(false, animated: false)
        try sendValueChanged(control)
        XCTAssertTrue(control.isOn)
        page.isEnabled = true
        control.setOn(false, animated: false)
        try sendValueChanged(control)
        table.layoutIfNeeded()
        XCTAssertEqual(actions, [.toggle(id: "notify", isOn: true), .toggle(id: "notify", isOn: false)])
        XCTAssertEqual(table.numberOfSections, 0)
        XCTAssertTrue(labels(in: table.backgroundView).contains { $0.text == "No settings" })
    }

    @MainActor func testAccessibilityTypeStacksValueAndPreservesSemanticsWhenReconfigured() throws {
        let row = SXXWTableRow(id: "size", title: "Text size", value: "Large", image: UIImage(systemName: "textformat"),
                               accessory: .checkmark)
        let page = SXXWTableViewController(sections: [.init(id: "display", rows: [row])])
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let path = IndexPath(row: 0, section: 0)
        let initial = try XCTUnwrap(table.cellForRow(at: path))
        XCTAssertTrue(initial.accessibilityTraits.contains(.selected))
        if #available(iOS 17.0, *) {
            page.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
            window.layoutIfNeeded()
            table.layoutIfNeeded()
            // UITableView can replace its visible cells during a system content-size change.
            let cell = try XCTUnwrap(table.cellForRow(at: path))
            XCTAssertEqual(cell.traitCollection.preferredContentSizeCategory, .accessibilityLarge)
            XCTAssertTrue(cell.accessibilityTraits.contains(.selected))
            let title = try XCTUnwrap(labels(in: cell.contentView).first { $0.text == row.title })
            let value = try XCTUnwrap(labels(in: cell.contentView).first { $0.text == row.value })
            let titleRect = title.convert(title.bounds, to: cell)
            let valueRect = value.convert(value.bounds, to: cell)
            XCTAssertGreaterThanOrEqual(valueRect.minY, titleRect.maxY)
            XCTAssertLessThanOrEqual(valueRect.maxY, cell.bounds.maxY)
        }
        let cell = try XCTUnwrap(table.cellForRow(at: path))
        page.update(sections: [.init(id: "display", rows: [
            .init(id: "size", title: "Size unavailable", isEnabled: false)
        ])])
        table.layoutIfNeeded()
        XCTAssertTrue(table.cellForRow(at: path) === cell)
        XCTAssertEqual(cell.accessoryType, .none)
        XCTAssertTrue(cell.accessibilityTraits.contains(.notEnabled))
        XCTAssertFalse(cell.accessibilityTraits.contains(.selected))
        XCTAssertEqual(cell.accessibilityLabel, "Size unavailable")
    }

    @MainActor func testInitialRowCentersOnceIncludingDataArrivingAfterMount() throws {
        let current = IndexPath(row: 130, section: 1)
        let rows = (1900...2100).map {
            SXXWTableRow(id: "year-\($0)", title: String($0), accessory: $0 == 2030 ? .checkmark : .none)
        }
        let sections: [SXXWTableSection] = [
            .init(id: "actions", rows: [.init(id: "now", title: "Today")]),
            .init(id: "years", header: "Years", rows: rows)
        ]
        for delayed in [false, true] {
            let page = SXXWTableViewController(sections: delayed ? [] : sections, initialScrollRowID: "year-2030")
            let window = mount(page)
            defer { window.isHidden = true }
            let table = try XCTUnwrap(page.tableView)
            if delayed { page.update(sections: sections) }
            table.layoutIfNeeded()
            let cell = try XCTUnwrap(table.cellForRow(at: current))
            XCTAssertEqual(cell.accessibilityIdentifier, "year-2030")
            XCTAssertEqual(cell.frame.midY, table.bounds.midY, accuracy: cell.bounds.height)
            let newPath = IndexPath(row: 80, section: 1)
            table.scrollToRow(at: newPath, at: .middle, animated: false)
            table.layoutIfNeeded()
            let offset = table.contentOffset
            try page.theme.controller.setMode(.dark)
            page.update(sections: sections, emptyText: "Choose a year")
            table.layoutIfNeeded()
            XCTAssertEqual(table.contentOffset.y, offset.y, accuracy: 0.5)
            XCTAssertNotNil(table.cellForRow(at: newPath))
        }
    }

    @MainActor func testNumericContentFollowsTheInterfaceDirection() throws {
        let row = SXXWTableRow(id: "year", title: "2026", subtitle: "12", value: "31", accessory: .checkmark)
        for rtl in [false, true] {
            let page = SXXWTableViewController(sections: [.init(id: "years", rows: [row])])
            page.tableView.semanticContentAttribute = rtl ? .forceRightToLeft : .forceLeftToRight
            let window = mount(page)
            defer { window.isHidden = true }
            let cell = try XCTUnwrap(page.tableView.cellForRow(at: IndexPath(row: 0, section: 0)))
            cell.layoutIfNeeded()
            let fields = labels(in: cell.contentView)
            let title = try XCTUnwrap(fields.first { $0.text == row.title })
            let subtitle = try XCTUnwrap(fields.first { $0.text == row.subtitle })
            let value = try XCTUnwrap(fields.first { $0.text == row.value })
            XCTAssertEqual(title.textAlignment, rtl ? .right : .left)
            XCTAssertEqual(subtitle.textAlignment, title.textAlignment)
            XCTAssertEqual(value.textAlignment, rtl ? .left : .right)
            let titleX = title.convert(title.bounds, to: cell).midX
            let valueX = value.convert(value.bounds, to: cell).midX
            XCTAssertEqual(titleX > valueX, rtl)
            page.tableView.semanticContentAttribute = rtl ? .forceLeftToRight : .forceRightToLeft
            page.tableView.layoutIfNeeded()
            cell.layoutIfNeeded()
            XCTAssertEqual(title.textAlignment, rtl ? .left : .right)
            XCTAssertEqual(value.textAlignment, rtl ? .right : .left)
            let newTitleX = title.convert(title.bounds, to: cell).midX
            let newValueX = value.convert(value.bounds, to: cell).midX
            XCTAssertEqual(newTitleX > newValueX, !rtl)
        }
    }

    @MainActor func testPreparedCellReflectsChangesMadeBeforeDisplay() throws {
        func sections(_ on: Bool) -> [SXXWTableSection] {
            [.init(id: "notifications", rows: (0..<60).map {
                .init(id: "topic-\($0)", title: "Topic \($0)", accessory: .toggle(on))
            })]
        }
        let page = SXXWTableViewController(sections: sections(false))
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let path = IndexPath(row: 51, section: 0)
        // UIKit may ask for a cell before it enters visibleCells.
        let prepared = try XCTUnwrap(table.dataSource?.tableView(table, cellForRowAt: path))
        let control = try XCTUnwrap(prepared.accessoryView as? UISwitch)
        XCTAssertFalse(table.visibleCells.contains(prepared))
        XCTAssertFalse(control.isOn)
        page.update(sections: sections(true))
        page.isEnabled = false
        try page.theme.controller.setMode(.dark)
        table.delegate?.tableView?(table, willDisplay: prepared, forRowAt: path)
        XCTAssertTrue(control.isOn)
        XCTAssertFalse(control.isEnabled)
        XCTAssertEqual(prepared.backgroundColor, page.theme.resolve(for: table.traitCollection).color(.backgroundCard))
    }

    @MainActor func testLinksReadOnlyValuesAndSwitchReuseAreDistinct() throws {
        func sections(_ row: SXXWTableRow) -> [SXXWTableSection] { [.init(id: "s", rows: [row])] }
        let info = SXXWTableRow(id: "about", title: "Version", value: "1.0", isSelectable: false)
        let page = SXXWTableViewController(sections: sections(info))
        let window = mount(page)
        defer { window.isHidden = true }
        let table = try XCTUnwrap(page.tableView)
        let path = IndexPath(row: 0, section: 0)
        let cell = try XCTUnwrap(table.cellForRow(at: path))
        var actions: [SXXWTableAction] = []
        page.onAction = { actions.append($0) }
        table.delegate?.tableView?(table, didSelectRowAt: path)
        XCTAssertTrue(actions.isEmpty)
        XCTAssertTrue(cell.accessibilityTraits.contains(.staticText))
        XCTAssertFalse(cell.accessibilityTraits.contains(.notEnabled))
        XCTAssertEqual(cell.accessibilityValue, "1.0")
        let image = UIGraphicsImageRenderer(size: CGSize(width: 29, height: 29)).image { context in
            context.fill(CGRect(x: 0, y: 0, width: 29, height: 29))
        }
        page.update(sections: sections(.init(id: info.id, title: "Homepage", image: image, accessory: .externalLink)))
        table.layoutIfNeeded()
        func findIcon(_ view: UIView) -> UIImageView? {
            if let icon = view as? UIImageView, icon.image === image { return icon }
            return view.subviews.lazy.compactMap { findIcon($0) }.first
        }
        XCTAssertEqual(try XCTUnwrap(findIcon(cell.contentView)).bounds.width, 29, accuracy: 0.5)
        XCTAssertTrue(cell.accessoryView is UIImageView)
        XCTAssertTrue(cell.accessibilityTraits.contains(.link))
        XCTAssertNil(cell.accessibilityValue)
        table.delegate?.tableView?(table, didSelectRowAt: path)
        page.update(sections: sections(.init(id: info.id, title: "Enable updates", accessory: .toggle(false))))
        table.layoutIfNeeded()
        XCTAssertTrue(cell.accessoryView is UISwitch)
        XCTAssertFalse(cell.accessibilityTraits.contains(.link))
        page.update(sections: sections(info))
        table.layoutIfNeeded()
        XCTAssertNil(cell.accessoryView)
        XCTAssertEqual(actions, [.select(id: info.id)])
    }
}
#endif
