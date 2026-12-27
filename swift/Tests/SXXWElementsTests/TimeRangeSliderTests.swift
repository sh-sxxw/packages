#if canImport(UIKit)
import XCTest
import UIKit
@testable import SXXWElementsUIKit

final class TimeRangeSliderTests: XCTestCase {
    @MainActor private func makeSlider() -> SXXWTimeRangeSlider {
        let slider = SXXWTimeRangeSlider(startLabel: "Start", endLabel: "End")
        slider.frame = CGRect(x: 0, y: 0, width: 260, height: 108)
        slider.labels = ["00", "06", "12", "18", "24"]
        slider.configure(duration: 240, selection: 60...180, step: 10, minimumSpan: 10)
        return slider
    }

    @MainActor func testHostCanRejectPreviewAndEndDoesNotRepeatChange() {
        let slider = makeSlider()
        var proposals: [ClosedRange<Int>] = [], ends: [ClosedRange<Int>] = [], cancels: [ClosedRange<Int>] = []
        slider.onValueChanged = { proposals.append($0) }
        slider.onEnd = { ends.append($0) }
        slider.onCancel = { cancels.append($0) }
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 66, y: 42)))
        slider.continueUserInteraction(at: CGPoint(x: 83, y: 45))
        XCTAssertEqual(slider.presentedSelection, 80...180)
        XCTAssertEqual(slider.selection, 60...180)
        slider.endUserInteraction(at: CGPoint(x: 84, y: 45))
        XCTAssertEqual(proposals, [80...180])
        XCTAssertEqual(ends, proposals)
        XCTAssertEqual(slider.presentedSelection, 60...180)
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 190, y: 42)))
        slider.continueUserInteraction(at: CGPoint(x: -20, y: 42))
        slider.setSelection(0...240)
        slider.endUserInteraction(at: nil, cancelled: true)
        XCTAssertEqual(cancels, [60...70])
        XCTAssertEqual(ends.count, 1)
        XCTAssertEqual(slider.presentedSelection, 0...240)
    }

    @MainActor func testPanPreservesDurationAndChangingScaleAbandonsDrag() {
        let slider = makeSlider()
        var ends = 0
        slider.onEnd = { _ in ends += 1 }
        slider.onValueChanged = { [weak slider] in slider?.setSelection($0) }
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 130, y: 40)))
        slider.continueUserInteraction(at: CGPoint(x: 1000, y: 42))
        XCTAssertEqual(slider.selection, 120...240)
        slider.continueUserInteraction(at: CGPoint(x: -160, y: 42))
        XCTAssertEqual(slider.selection, 0...120)
        slider.endUserInteraction(at: CGPoint(x: 130, y: 42))
        XCTAssertEqual(slider.selection, 60...180)
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 70, y: 40)))
        slider.configure(duration: 90000, selection: 0...90000, step: 60)
        slider.endUserInteraction(at: CGPoint(x: 10, y: 42))
        XCTAssertEqual(ends, 1)
        XCTAssertEqual(slider.selection, 0...90000)
        slider.configure(duration: 0, selection: -10...60, step: 0)
        XCTAssertEqual(slider.selection, 0...0)
        XCTAssertFalse(slider.beginUserInteraction(at: .zero))
    }

    @MainActor func testShortFinalIntervalCanReachBothBoundaries() {
        let slider = makeSlider()
        slider.configure(duration: 240, selection: 5...235, step: 60)
        slider.onValueChanged = { [weak slider] in slider?.setSelection($0) }
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 15, y: 42)))
        slider.endUserInteraction(at: CGPoint(x: 10, y: 42))
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 245, y: 42)))
        slider.endUserInteraction(at: CGPoint(x: 250, y: 42))
        XCTAssertEqual(slider.selection, 0...240)
    }

    @MainActor func testSingleSecondAndStackedHandlesAreAdjustableIndependently() throws {
        let slider = makeSlider()
        slider.configure(duration: 240, selection: 120...120, step: 1)
        slider.valueFormatter = { "\($0)s" }
        slider.onValueChanged = { [weak slider] in slider?.setSelection($0) }
        let handles = try XCTUnwrap(slider.accessibilityElements as? [UIAccessibilityElement])
        XCTAssertEqual(handles.map(\.accessibilityLabel), ["Start", "End"])
        XCTAssertLessThan(handles[0].accessibilityFrameInContainerSpace.midY, handles[1].accessibilityFrameInContainerSpace.midY)
        handles[0].accessibilityDecrement()
        handles[1].accessibilityIncrement()
        XCTAssertEqual(slider.selection, 119...121)
        XCTAssertEqual(handles.map(\.accessibilityValue), ["119s", "121s"])
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 129, y: 20)))
        slider.endUserInteraction(at: CGPoint(x: 118, y: 20))
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 131, y: 64)))
        slider.endUserInteraction(at: CGPoint(x: 140, y: 64))
        XCTAssertEqual(slider.selection, 108...130)
        slider.isEnabled = false
        handles[1].accessibilityIncrement()
        XCTAssertEqual(slider.selection, 108...130)
    }

    @MainActor func testPartialBucketTapDoesNotMoveRangeOrFireAfterDragging() {
        let slider = makeSlider()
        slider.frame.size.width = 250
        slider.configure(duration: 23 * 3600, selection: 6 * 3600...18 * 3600, step: 60)
        slider.distribution = [12, 0, 5, 9]
        slider.lastBinFraction = 5.0 / 6
        var taps: [Int] = [], ends = 0
        slider.onBarTap = { taps.append($0) }
        slider.onEnd = { _ in ends += 1 }
        slider.onValueChanged = { [weak slider] in slider?.setSelection($0) }
        for x in [10, 69, 70, 189, 190, 240] {
            let point = CGPoint(x: x, y: 44)
            XCTAssertTrue(slider.beginUserInteraction(at: point))
            slider.endUserInteraction(at: point)
        }
        XCTAssertEqual(taps, [0, 0, 1, 2, 3, 3])
        XCTAssertEqual(ends, 0)
        XCTAssertEqual(slider.selection, 21600...64800)
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 70, y: 44)))
        slider.endUserInteraction(at: CGPoint(x: 80, y: 44))
        XCTAssertEqual(slider.selection, 25200...64800)
        XCTAssertEqual(taps.count, 6)
        XCTAssertEqual(ends, 1)
    }

    @MainActor func testInheritsBrandAndRepaintsWhileRetainingSelection() throws {
        let slider = makeSlider()
        slider.distribution = Array(1...24)
        let container = UIView(frame: slider.frame)
        let theme = SXXWUIKitTheme()
        container.sxxwTheme = theme
        container.addSubview(slider)
        func render() -> Data {
            container.layoutIfNeeded()
            return UIGraphicsImageRenderer(bounds: slider.bounds).pngData { slider.layer.render(in: $0.cgContext) }
        }
        let before = render()
        XCTAssertTrue(slider.theme === theme)
        let changed = try SXXWThemeOverrides.empty.withColor(.brandDefault, SXXWColor(hex: "#FF7800"))
        try theme.controller.update(.init(light: changed, dark: changed))
        XCTAssertNotEqual(before, render())
        let local = SXXWUIKitTheme()
        slider.setTheme(local)
        XCTAssertTrue(slider.theme === local)
        slider.inheritTheme()
        XCTAssertTrue(slider.theme === theme)
        XCTAssertEqual(slider.selection, 60...180)
    }
}
#endif
