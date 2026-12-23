#if canImport(UIKit)
import UIKit
import XCTest
@testable import SXXWElementsUIKit

final class LoadingPillTests: XCTestCase {
    @MainActor func testDelayedDisplayUsesLatestMessageAndCancelsCompletedWork() {
        let theme = SXXWUIKitTheme()
        let completed = SXXWLoadingPill(theme: theme, displayDelay: 0.01)
        let active = SXXWLoadingPill(theme: theme, displayDelay: 0.01)
        completed.message = "One"
        completed.message = nil
        active.message = "One"
        active.message = "Two"
        XCTAssertTrue(active.isHidden)
        let deadline = expectation(description: "Delayed presentation")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { deadline.fulfill() }
        wait(for: [deadline], timeout: 2)
        XCTAssertTrue(completed.isHidden)
        XCTAssertFalse(active.isHidden)
        XCTAssertEqual(active.accessibilityLabel, "Two")
    }

    @MainActor func testFadeReversesWithoutLosingProgressAndRespectsReducedMotion() throws {
        let pill = SXXWLoadingPill(theme: SXXWUIKitTheme())
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 360, height: 640))
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(pill)
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let row = try XCTUnwrap(pill.subviews.compactMap { $0 as? UIStackView }.first)
        let progress = try XCTUnwrap(row.arrangedSubviews.first as? SXXWProgress)
        let clock = pill.elementMotion
        var now: CFTimeInterval = 0
        clock.automaticallyTicks = false
        clock.reducedMotionOverride = false
        clock.timeSource = { now }
        pill.message = "First"
        now = 0.3
        clock.sampleNow()
        XCTAssertEqual(pill.alpha, 1)
        pill.message = nil
        now = 0.4
        clock.sampleNow()
        let interrupted = pill.alpha
        XCTAssertGreaterThan(interrupted, 0)
        XCTAssertLessThan(interrupted, 1)
        pill.message = "Second"
        XCTAssertEqual(pill.alpha, interrupted, accuracy: 0.001)
        now = 0.7
        clock.sampleNow()
        XCTAssertTrue(progress.isAnimating)
        XCTAssertFalse(pill.isHidden)
        XCTAssertEqual(pill.alpha, 1)
        clock.reducedMotionOverride = nil
        pill.prefersReducedMotion = true
        pill.message = nil
        XCTAssertTrue(pill.isHidden)
        XCTAssertFalse(progress.isAnimating)
    }

    @MainActor func testLongMessageWrapsAndAdaptsToThemeWithoutBlockingTouches() throws {
        let theme = SXXWUIKitTheme()
        let pill = SXXWLoadingPill(theme: theme)
        let row = try XCTUnwrap(pill.subviews.compactMap { $0 as? UIStackView }.first)
        let label = try XCTUnwrap(row.arrangedSubviews.last as? UILabel)
        pill.message = "One"
        let shortHeight = pill.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height
        pill.message = String(repeating: "Loading more items ", count: 6)
        for mode in [SXXWThemeMode.light, .dark] {
            try theme.controller.setMode(mode)
            let resolved = theme.resolve(for: pill.traitCollection)
            XCTAssertEqual(label.textColor, resolved.color(.contentPrimary))
            XCTAssertEqual(label.font, resolved.font(.labelLarge))
            XCTAssertEqual(label.text, pill.message)
            let size = pill.systemLayoutSizeFitting(CGSize(width: 220, height: 0),
                                                    withHorizontalFittingPriority: .required,
                                                    verticalFittingPriority: .fittingSizeLevel)
            XCTAssertGreaterThan(size.height, shortHeight)
            XCTAssertFalse(pill.isUserInteractionEnabled)
        }
    }
}
#endif
