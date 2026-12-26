#if canImport(UIKit)
import XCTest
@testable import SXXWElementsUIKit

private final class MonthPan: UIPanGestureRecognizer {
    private var phase = UIGestureRecognizer.State.possible
    private var distance: CGFloat = 0
    private var speed: CGFloat = 0

    override var state: UIGestureRecognizer.State { get { phase } set { phase = newValue } }
    override func translation(in view: UIView?) -> CGPoint { CGPoint(x: distance, y: 0) }
    override func velocity(in view: UIView?) -> CGPoint { CGPoint(x: speed, y: 0) }

    func send(_ state: UIGestureRecognizer.State, to grid: SXXWMonthGrid, x: CGFloat, speed: CGFloat = 0) {
        phase = state
        distance = x
        self.speed = speed
        grid.drag(self)
    }
}

final class MonthGridTests: XCTestCase {
    private typealias Grid = SXXWMonthGrid

    private func page(_ key: String, firstWeekday: Int = 1, selected: Int? = 1) throws -> Grid.Page {
        let month = try SXXWCivilDate(key: key)
        let markers: [Grid.Marker] = [.none, .dot, .ring, .ellipsis, .hexagon]
        let days = (1...SXXWCivilDate.days(in: month.month, year: month.year)).map { day in
            Grid.Day(title: String(day), marker: markers[(day - 1) % markers.count], isEnabled: day != 4,
                     accessibilityLabel: "Date \(day)", accessibilityValue: "Value \(day)",
                     accessibilityIdentifier: "\(month.month)-\(day)")
        }
        return Grid.Page(month: month, firstWeekday: firstWeekday,
                         weekdayLabels: (0..<7).map { String(($0 + firstWeekday - 1) % 7 + 1) },
                         days: days, selectedDay: selected)
    }

    @MainActor private func mount(_ grid: Grid) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let host = UIViewController()
        window.rootViewController = host
        grid.frame = CGRect(origin: .zero, size: grid.sizeThatFits(.zero))
        host.view.addSubview(grid)
        window.makeKeyAndVisible()
        host.view.layoutIfNeeded()
        grid.elementMotion.automaticallyTicks = false
        grid.elementMotion.reducedMotionOverride = false
        return window
    }

    @MainActor private func active(_ grid: Grid) throws -> UIView {
        try XCTUnwrap(grid.subviews.first { !$0.isHidden && !$0.accessibilityElementsHidden })
    }

    @MainActor private func button(_ grid: Grid, _ id: String) throws -> UIButton {
        let panel = try active(grid)
        return try XCTUnwrap(panel.subviews.compactMap { $0 as? UIButton }.first { !$0.isHidden && $0.accessibilityIdentifier == id })
    }

    @MainActor func testFixedRowsLeapDaysWeekStartsAndMirroring() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        XCTAssertEqual(grid.sizeThatFits(.zero), CGSize(width: 308, height: 292))
        grid.frame = CGRect(origin: .zero, size: grid.sizeThatFits(.zero))
        grid.update(try page("2026-02-28"))
        grid.layoutIfNeeded()
        XCTAssertEqual(try button(grid, "2-1").frame, CGRect(x: 0, y: 28, width: 44, height: 44))
        XCTAssertEqual(try button(grid, "2-28").frame.maxY, 204)
        grid.update(try page("2026-08-01"))
        XCTAssertEqual(try button(grid, "8-31").frame.maxY, 292)
        XCTAssertEqual(grid.intrinsicContentSize.height, 292)
        grid.update(try page("2024-02-01", firstWeekday: 2, selected: 29))
        XCTAssertEqual(try button(grid, "2-1").frame.minX, 132)
        XCTAssertTrue(try button(grid, "2-29").isSelected)
        XCTAssertEqual(try active(grid).subviews.compactMap { $0 as? UIButton }.filter { !$0.isHidden }.count, 29)
        grid.semanticContentAttribute = .forceRightToLeft
        grid.frame.size.width = 350
        grid.layoutIfNeeded()
        XCTAssertEqual(try button(grid, "2-2").frame.minX, 100)
        XCTAssertEqual(try button(grid, "2-29").frame, grid.indicatorFrame)
        XCTAssertEqual(try active(grid).subviews.compactMap { $0 as? UILabel }.first?.frame.minX, 300)
    }

    @MainActor func testHostOwnsSelectionAndRetainsButtonsAndAccessibility() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        let original = try page("2026-12-01")
        grid.update(original)
        var selected: [Int] = []
        grid.onSelect = { selected.append($0) }
        let first = try button(grid, "12-1"), target = try button(grid, "12-5")
        let disabled = try button(grid, "12-4")
        XCTAssertEqual(target.accessibilityLabel, "Date 5")
        XCTAssertEqual(target.accessibilityValue, "Value 5")
        XCTAssertFalse(disabled.isEnabled)
        XCTAssertFalse(disabled.accessibilityActivate())
        _ = first.accessibilityActivate()
        _ = target.accessibilityActivate()
        XCTAssertEqual(selected, [5])
        XCTAssertTrue(first.isSelected)
        XCTAssertFalse(target.isSelected)
        grid.select(day: 5, animated: true)
        _ = target.accessibilityActivate()
        XCTAssertTrue(target.isSelected)
        XCTAssertTrue(target.accessibilityTraits.contains(.selected))
        XCTAssertFalse(first.isSelected)
        grid.select(day: nil, animated: true)
        XCTAssertNil(grid.indicatorFrame)
        grid.isEnabled = false
        grid.update(original)
        _ = first.accessibilityActivate()
        _ = target.accessibilityActivate()
        XCTAssertFalse(target.isEnabled)
        grid.isEnabled = true
        XCTAssertTrue(target.isEnabled)
        XCTAssertFalse(disabled.isEnabled)
        XCTAssertTrue(try button(grid, "12-5") === target)
        XCTAssertEqual(selected, [5])
    }

    @MainActor func testMovingSelectionReversesFromCurrentFrameAndFinishesWhenMotionReduced() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        let window = mount(grid)
        defer { window.isHidden = true }
        var now: CFTimeInterval = 0
        let clock = grid.elementMotion
        clock.timeSource = { now }
        grid.update(try page("2026-08-01"))
        grid.select(day: 30, animated: true)
        now = 0.08
        clock.sampleNow()
        let middle = try XCTUnwrap(grid.indicatorFrame)
        XCTAssertGreaterThan(middle.midY, try button(grid, "8-1").frame.midY)
        XCTAssertLessThan(middle.midY, try button(grid, "8-30").frame.midY)
        grid.select(day: 5, animated: true)
        XCTAssertEqual(middle, grid.indicatorFrame)
        let target = try button(grid, "8-5")
        XCTAssertTrue(target.isSelected)
        grid.tintColor = .systemPink
        XCTAssertEqual(target.titleColor(for: .normal), grid.tintColor)
        clock.reducedMotionOverride = nil
        grid.prefersReducedMotion = true
        XCTAssertEqual(grid.indicatorFrame, target.frame)
        XCTAssertNotEqual(target.titleColor(for: .normal), grid.tintColor)
        XCTAssertFalse(clock.contains("selection"))
        grid.select(day: 2, animated: true)
        XCTAssertEqual(grid.indicatorFrame, try button(grid, "8-2").frame)
    }

    @MainActor func testFilledTitleOverrideTracksChangesAndRestoresTheme() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        let window = mount(grid)
        defer { window.isHidden = true }
        grid.selectedTitleColor = .systemBackground
        grid.tintColor = .systemTeal
        grid.update(try page("2026-12-01", selected: 5))
        let selected = try button(grid, "12-5")
        XCTAssertEqual(selected.titleColor(for: .normal), .systemBackground)
        XCTAssertEqual(try button(grid, "12-10").titleColor(for: .normal), grid.tintColor)
        grid.selectedTitleColor = .black
        XCTAssertEqual(selected.titleColor(for: .normal), .black)
        grid.update(try page("2027-01-01", selected: 10), animated: true)
        grid.elementMotion.finishAll()
        let promoted = try button(grid, "1-10")
        XCTAssertEqual(promoted.titleColor(for: .normal), .black)
        try grid.theme.controller.setMode(.dark)
        XCTAssertEqual(promoted.titleColor(for: .normal), .black)
        grid.selectedTitleColor = nil
        let theme = grid.theme.resolve(for: grid.traitCollection)
        XCTAssertEqual(promoted.titleColor(for: .normal), theme.componentColor(.datePickerEndpointForeground))
        grid.select(day: 2, animated: false)
        XCTAssertEqual(promoted.titleColor(for: .normal), .systemTeal)
        XCTAssertEqual(try button(grid, "1-2").titleColor(for: .normal), theme.componentColor(.datePickerValue))
    }

    @MainActor func testDeferredResponseInRTLAndResizeWhileDragging() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        grid.semanticContentAttribute = .forceRightToLeft
        let window = mount(grid)
        defer { window.isHidden = true }
        let december = try page("2026-12-01"), january = try page("2027-01-01")
        var requests: [Int] = []
        grid.onPage = { requests.append($0) }
        grid.update(december, next: january)
        let pan = MonthPan()
        pan.send(.began, to: grid, x: 105)
        pan.send(.ended, to: grid, x: 105)
        XCTAssertEqual(requests, [1])
        grid.update(january, previous: december)
        XCTAssertEqual(try active(grid).frame.minX, -203, accuracy: 0.001)
        grid.elementMotion.finishAll()
        pan.send(.began, to: grid, x: -100)
        grid.frame.size.width = 350
        grid.layoutIfNeeded()
        pan.send(.ended, to: grid, x: -120)
        XCTAssertEqual(requests, [1])
        XCTAssertEqual(try active(grid).frame, grid.bounds)
        XCTAssertEqual(grid.indicatorFrame, try button(grid, "1-1").frame)
        XCTAssertEqual(grid.subviews.filter { !$0.isHidden }.count, 1)
    }

    @MainActor func testControlledAccessibilityPagingMirrorsAndRespectsBounds() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        let december = try page("2026-12-01"), january = try page("2027-01-01")
        grid.update(december, next: january)
        var requests: [Int] = []
        grid.onPage = { requests.append($0) }
        XCTAssertFalse(grid.accessibilityScroll(.right))
        XCTAssertTrue(grid.accessibilityScroll(.left))
        XCTAssertTrue(try button(grid, "12-1").isSelected)
        grid.semanticContentAttribute = .forceRightToLeft
        XCTAssertTrue(grid.accessibilityScroll(.right))
        grid.update(january, previous: december, animated: true)
        XCTAssertFalse(grid.accessibilityScroll(.next))
        XCTAssertTrue(grid.accessibilityScroll(.previous))
        XCTAssertTrue(grid.accessibilityScroll(.left))
        grid.isEnabled = false
        XCTAssertFalse(grid.accessibilityScroll(.left))
        XCTAssertEqual(requests, [1, 1, -1, -1])
    }

    @MainActor func testDraggingFollowsFingerSuppressesTapsAndSpringsBackOnCancellationAndRefusal() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        let window = mount(grid)
        defer { window.isHidden = true }
        let pan = MonthPan()
        var now: CFTimeInterval = 0
        let clock = grid.elementMotion
        clock.timeSource = { now }
        grid.update(try page("2026-12-01"), next: try page("2027-01-01"))
        var requests: [Int] = []
        grid.onPage = { requests.append($0) }
        grid.onSelect = { _ in XCTFail("Drag should not select a date") }
        let original = try active(grid)
        pan.send(.began, to: grid, x: -95)
        XCTAssertEqual(original.frame.minX, -95)
        let preview = try XCTUnwrap(grid.subviews.first { $0 !== original && !$0.isHidden })
        XCTAssertEqual(preview.frame.minX, 213)
        XCTAssertTrue(preview.accessibilityElementsHidden)
        XCTAssertFalse(preview.isUserInteractionEnabled)
        _ = try button(grid, "12-5").accessibilityActivate()
        pan.send(.cancelled, to: grid, x: -95)
        now = 0.08
        clock.sampleNow()
        XCTAssertGreaterThan(original.frame.minX, -95)
        XCTAssertLessThan(original.frame.minX, 0)
        _ = try button(grid, "12-5").accessibilityActivate()
        clock.finishAll()
        XCTAssertTrue(requests.isEmpty)
        XCTAssertEqual(original.frame.minX, 0)
        XCTAssertTrue(preview.isHidden)
        pan.send(.began, to: grid, x: -30)
        pan.send(.ended, to: grid, x: -30, speed: -1200)
        XCTAssertEqual(requests, [1])
        clock.finishAll()
        XCTAssertTrue(original === (try active(grid)))
        XCTAssertEqual(original.frame.minX, 0)
        pan.send(.began, to: grid, x: 120)
        pan.send(.ended, to: grid, x: 120)
        clock.finishAll()
        XCTAssertEqual(requests, [1])
    }

    @MainActor func testCommittedSwipePromotesPreviewAndRapidArrowsNeverLeaveAGap() throws {
        let grid = Grid(theme: SXXWUIKitTheme())
        let window = mount(grid)
        defer { window.isHidden = true }
        let december = try page("2026-12-01"), january = try page("2027-01-01")
        let february = try page("2027-02-01")
        var now: CFTimeInterval = 0
        let clock = grid.elementMotion
        clock.timeSource = { now }
        grid.update(december, next: january)
        var requests: [Int] = []
        grid.onPage = { [weak grid] delta in
            requests.append(delta)
            grid?.update(january, previous: december, next: february)
        }
        let pan = MonthPan()
        pan.send(.began, to: grid, x: -110)
        pan.send(.ended, to: grid, x: -110)
        XCTAssertEqual(try active(grid).frame.minX, 198)
        XCTAssertTrue(try button(grid, "1-1").isSelected)
        XCTAssertFalse(grid.accessibilityScroll(.next))
        now = 0.04
        clock.sampleNow()
        func checkCoverage() {
            let panels = grid.subviews.filter { !$0.isHidden }.map(\.frame).sorted { $0.minX < $1.minX }
            XCTAssertEqual(panels.count, 2)
            guard panels.count == 2 else { return }
            XCTAssertLessThanOrEqual(panels[0].minX, 0)
            XCTAssertEqual(panels[0].maxX, panels[1].minX, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(panels[1].maxX, grid.bounds.width)
        }
        checkCoverage()
        let x = try active(grid).frame.minX
        grid.update(february, animated: true)
        XCTAssertEqual(try active(grid).frame.minX, x)
        checkCoverage()
        grid.update(january, animated: true)
        XCTAssertEqual(try active(grid).frame.maxX, x, accuracy: 0.001)
        checkCoverage()
        now = 0.09
        clock.sampleNow()
        grid.update(december, animated: true)
        checkCoverage()
        clock.finishAll()
        XCTAssertEqual(try active(grid).frame, grid.bounds)
        XCTAssertTrue(try button(grid, "12-1").isSelected)
        XCTAssertEqual(requests, [1])
    }
}
#endif
