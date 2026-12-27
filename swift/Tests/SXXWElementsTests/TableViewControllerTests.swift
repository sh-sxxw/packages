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
        XCTAssertEqual(table.dataSource?.tableView?(table, titleForHeaderInSection: 0), general.header)
        XCTAssertEqual(table.dataSource?.tableView?(table, titleForFooterInSection: 0), general.footer)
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
