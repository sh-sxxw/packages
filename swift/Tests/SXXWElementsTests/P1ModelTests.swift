#if canImport(UIKit)
import XCTest
@testable import SXXWElementsUIKit

/// Independent contract examples. No render clock, global date or timezone.
final class P1ModelTests: XCTestCase {
    func testCivilDatesRejectInvalidDaysIncludingDecodedData() throws {
        for key in ["0000-01-01", "2026-02-29", "1900-02-29", "2026-04-31", "2026-13-01", "2026-00-01", "2026-01-00", "2026-2-03", "2026-02-03Z"] {
            XCTAssertThrowsError(try SXXWCivilDate(key: key), key)
        }
        XCTAssertEqual(try day("2000-02-29").key, "2000-02-29")
        let invalidDay = Data(#"{"year":2026,"month":2,"day":31}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(SXXWCivilDate.self, from: invalidDay))
        let reversed = Data(#"{"start":{"year":2026,"month":3,"day":2},"end":{"year":2026,"month":3,"day":1}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(SXXWDateRange.self, from: reversed))
    }

    func testDateOrdinalsAndArithmeticAtCalendarBoundaries() throws {
        let known: [(String, Int, Int)] = [
            ("0001-01-01", 1, 0),
            ("1970-01-01", 719163, 3),
            ("2000-01-01", 730120, 5),
            ("9999-12-31", 3652059, 4)
        ]
        for (key, ordinal, weekday) in known {
            let value = try day(key)
            XCTAssertEqual(value.ordinal, ordinal, key)
            XCTAssertEqual(value.weekday, weekday, key)
            XCTAssertEqual(SXXWCivilDate.fromOrdinal(ordinal), value, key)
            XCTAssertEqual(try JSONDecoder().decode(SXXWCivilDate.self, from: JSONEncoder().encode(value)), value)
        }
        XCTAssertNil(SXXWCivilDate.fromOrdinal(0))
        XCTAssertNil(SXXWCivilDate.fromOrdinal(3652060))
        XCTAssertNil(try day("0001-01-01").addingDays(-1))
        XCTAssertNil(try day("9999-12-31").addingDays(1))
        XCTAssertNil(try day("2000-01-01").addingDays(Int.max))
        XCTAssertNil(try day("2000-01-01").addingMonths(Int.min))
        XCTAssertEqual(try day("2024-01-31").addingMonths(1), try day("2024-02-29"))
        XCTAssertEqual(try day("2023-01-31").addingMonths(1), try day("2023-02-28"))
        XCTAssertEqual(try day("2024-02-28").addingDays(2), try day("2024-03-01"))
    }

    func testRangeConstraintsIncludeInteriorDisabledDatesAndOneDayRanges() throws {
        let start = try day("2026-03-01"), blocked = try day("2026-03-03"), end = try day("2026-03-10")
        let constraints = try SXXWDateConstraints(minimum: start, maximum: end, disabledDates: [blocked])
        XCTAssertFalse(constraints.allows(try SXXWDateRange(start: start, end: end)))
        XCTAssertFalse(constraints.allows(blocked))
        XCTAssertTrue(constraints.allows(try SXXWDateRange(start: end, end: end)))
        XCTAssertFalse(constraints.allows(try day("2026-02-28")))
        XCTAssertFalse(constraints.allows(try day("2026-03-11")))
        XCTAssertThrowsError(try SXXWDateConstraints(minimum: end, maximum: start))
        XCTAssertThrowsError(try SXXWDateRange(start: end, end: start))
    }

    func testSingleDateDraftPreservesHostUntilConfirmationAndCancel() throws {
        let committed = try day("2026-03-01"), candidate = try day("2026-03-05")
        var draft = SXXWDateSelectionDraft(date: committed)
        XCTAssertTrue(draft.select(candidate))
        XCTAssertEqual(draft.start, candidate)
        XCTAssertEqual(draft.committedDate, committed)
        draft.synchronize(date: committed)
        XCTAssertEqual(draft.start, candidate, "Same-value refresh must retain the unconfirmed edit")
        draft.cancel()
        XCTAssertEqual(draft.start, committed)
        var empty = SXXWDateSelectionDraft(date: nil)
        XCTAssertNil(empty.start)
        XCTAssertFalse(empty.canConfirm)
        XCTAssertTrue(empty.select(candidate))
        XCTAssertTrue(empty.canConfirm)
        XCTAssertNil(empty.committedDate)
        empty.cancel()
        XCTAssertNil(empty.start)
    }

    func testRangeDraftCanRestartBeyondDisabledDayAndResetToLatestHost() throws {
        let one = try day("2026-03-01"), three = try day("2026-03-03"), five = try day("2026-03-05"), six = try day("2026-03-06")
        let constraints = try SXXWDateConstraints(minimum: one, disabledDates: [three])
        var draft = SXXWDateSelectionDraft(range: nil, constraints: constraints)
        XCTAssertTrue(draft.select(one))
        XCTAssertTrue(draft.select(five))
        XCTAssertEqual(draft.start, five, "A blocked crossing starts a new anchor instead of trapping the selection")
        XCTAssertNil(draft.end)
        XCTAssertFalse(draft.canConfirm)
        XCTAssertTrue(draft.select(five))
        XCTAssertTrue(draft.canConfirm, "A single-day range is valid")
        XCTAssertNil(draft.committedRange)
        let host = try SXXWDateRange(start: five, end: six)
        draft.synchronize(range: host)
        XCTAssertEqual(draft.range, host)
        XCTAssertTrue(draft.select(six))
        XCTAssertNil(draft.end)
        draft.synchronize(range: host)
        XCTAssertEqual(draft.start, six)
        XCTAssertNil(draft.end, "An unchanged host must not overwrite the new anchor")
        draft.cancel()
        XCTAssertEqual(draft.range, host)
    }

    func testChangingDateConstraintsDoesNotRewriteCommittedValue() throws {
        let old = try day("2026-03-01"), next = try day("2026-03-02")
        var draft = SXXWDateSelectionDraft(date: old)
        draft.constraints = try SXXWDateConstraints(minimum: next)
        XCTAssertEqual(draft.committedDate, old)
        XCTAssertEqual(draft.start, old)
        XCTAssertFalse(draft.canConfirm)
        XCTAssertTrue(draft.select(next))
        XCTAssertTrue(draft.canConfirm)
        XCTAssertEqual(draft.committedDate, old)
        draft.cancel()
        XCTAssertEqual(draft.start, old)
        XCTAssertFalse(draft.canConfirm)
    }

    func testSliderGridIncludesUnequalFinalSegmentAndClampsFiniteValues() throws {
        let scale = try SXXWSliderConfiguration(minimum: 0, maximum: 10, step: 3)
        for (input, expected) in [(-1.0, 0.0), (1.5, 3), (8, 9), (9.4, 9), (9.5, 10), (10, 10), (99, 10)] {
            XCTAssertEqual(try scale.normalized(input), expected, accuracy: 1e-12, "input \(input)")
        }
        XCTAssertEqual(scale.adjacent(10, direction: -1), 9)
        XCTAssertEqual(scale.adjacent(9, direction: 1), 10)
        XCTAssertEqual(scale.adjacent(0, direction: -1), 0)
        let endpoints = try SXXWSliderConfiguration(minimum: 0, maximum: 2, step: 4)
        XCTAssertEqual(try endpoints.normalized(1), 2)
    }

    func testSliderDefaultIsContinuousAndRejectsInvalidConfiguration() throws {
        let continuous = try SXXWSliderConfiguration(minimum: 0, maximum: 1)
        XCTAssertEqual(try continuous.normalized(0.375), 0.375)
        for value in [Double.nan, Double.infinity, -Double.infinity] {
            XCTAssertThrowsError(try continuous.normalized(value))
        }
        XCTAssertThrowsError(try SXXWSliderConfiguration(minimum: 1, maximum: 1))
        XCTAssertThrowsError(try SXXWSliderConfiguration(minimum: 2, maximum: 1))
        XCTAssertThrowsError(try SXXWSliderConfiguration(minimum: -.greatestFiniteMagnitude, maximum: .greatestFiniteMagnitude))
        for step in [0.0, -1, Double.nan, Double.infinity] {
            XCTAssertThrowsError(try SXXWSliderConfiguration(step: step))
        }
    }

    func testSliderTinyRepresentableIntervalsDoNotOverflowOrLoseKeyboardEndpoint() throws {
        let fine = try SXXWSliderConfiguration(minimum: 0, maximum: 1, step: .leastNonzeroMagnitude)
        XCTAssertEqual(try fine.normalized(0.5), 0.5)
        let tiny = try SXXWSliderConfiguration(minimum: 0, maximum: .leastNonzeroMagnitude, step: nil)
        XCTAssertEqual(tiny.adjacent(0, direction: 1), Double.leastNonzeroMagnitude)
        XCTAssertEqual(tiny.adjacent(.leastNonzeroMagnitude, direction: -1), 0)
    }

    func testSliderAdjacencyKeepsShortTailAndDistinctDenseGridPoints() throws {
        let tail = try SXXWSliderConfiguration(minimum: 0, maximum: 9.0.nextUp, step: 3)
        XCTAssertEqual(tail.adjacent(tail.maximum, direction: -1), 9)
        XCTAssertEqual(tail.adjacent(9, direction: 1), tail.maximum)

        let asymmetric = try SXXWSliderConfiguration(minimum: -1e20, maximum: 1, step: 1e20)
        XCTAssertEqual(asymmetric.adjacent(asymmetric.maximum, direction: -1), 0)
        XCTAssertEqual(asymmetric.adjacent(0, direction: 1), asymmetric.maximum)

        let large = 2_251_799_813_685_248.0
        let unitScale = try SXXWSliderConfiguration(minimum: 0, maximum: large+10, step: 1)
        XCTAssertEqual(unitScale.adjacent(large, direction: -1), large-1)
        XCTAssertEqual(unitScale.adjacent(large, direction: 1), large+1)

        let epsilon = Double.ulpOfOne, low = 1.5
        let dense = try SXXWSliderConfiguration(minimum: low, maximum: low+10*epsilon, step: 1.25*epsilon)
        let earlier = low+2*epsilon, later = low+4*epsilon
        XCTAssertEqual(try dense.normalized(earlier), earlier)
        XCTAssertEqual(dense.adjacent(earlier, direction: 1), later)
        XCTAssertEqual(dense.adjacent(later, direction: -1), earlier)

        let continuous = try SXXWSliderConfiguration(minimum: -1e20, maximum: 1)
        XCTAssertEqual(continuous.value(at: 0), continuous.minimum)
        XCTAssertEqual(continuous.value(at: 1), continuous.maximum)
    }

    func testSliderLargeGridIndexRetainsLocalStepAndRoundTrips() throws {
        let scale = try SXXWSliderConfiguration(minimum: -1e16, maximum: 1, step: 0.01)
        let lower = -0.001833182882783153, upper = 0.008166817117216847
        XCTAssertEqual(try scale.normalized(0), lower)
        XCTAssertEqual(try scale.normalized(lower), lower)
        XCTAssertEqual(scale.adjacent(lower, direction: 1), upper)
        XCTAssertEqual(try scale.normalized(upper), upper)
        XCTAssertEqual(scale.adjacent(upper, direction: -1), lower)
        XCTAssertEqual(scale.adjacent(0.01816681711721685, direction: -1), upper)
    }

    func testSliderDecimalMidpointsRoundUpWithoutMovingNearbyValues() throws {
        let scale = try SXXWSliderConfiguration(minimum: 0, maximum: 1, step: 0.1)
        XCTAssertEqual(try scale.normalized(0.15), 0.2, accuracy: 1e-14)
        XCTAssertEqual(try scale.normalized(0.149999), 0.1, accuracy: 1e-14)
        XCTAssertEqual(try scale.normalized(0.1), 0.1)
        for value in [0.0, 0.05, 0.15, 0.25, 0.95, 1.0] {
            let once = try scale.normalized(value)
            XCTAssertEqual(try scale.normalized(once), once, "Snapping must be idempotent for \(value)")
        }
    }

    func testNumberFormattingKeepsEditingDraftsAndStrictCanonicalStrings() {
        let formatter = SXXWInputNumberFormat()
        for draft in ["", "-", ".", "-.", "0012.", "12.00"] {
            XCTAssertTrue(SXXWInputNumberFormat.isCanonical(draft), draft)
            XCTAssertEqual(formatter.canonicalize(formatter.display(draft)), draft)
        }
        for invalid in ["12\n", "12\r\n", "1e3", "+1", "1,000", "１２", "1.2.3"] {
            XCTAssertFalse(SXXWInputNumberFormat.isCanonical(invalid), invalid.debugDescription)
        }
        XCTAssertEqual(formatter.canonicalize("a-1"), "1")
        XCTAssertEqual(formatter.canonicalize("-1,234.50"), "-1234.50")
        XCTAssertEqual(formatter.display("0012.00"), "0,012.00")
        let alternate = SXXWInputNumberFormat(groupSeparator: "\u{202F}", decimalSeparator: ",")
        XCTAssertEqual(alternate.display("-1234.50"), "-1\u{202F}234,50")
        XCTAssertEqual(alternate.canonicalize("-1\u{202F}234,50"), "-1234.50")
    }

    func testNumberFormattingMapsBothSelectionEdgesAcrossGrouping() {
        let formatter = SXXWInputNumberFormat()
        let selection = formatter.format("12345.60", selection: NSRange(location: 1, length: 4))
        XCTAssertEqual(selection.canonical, "12345.60")
        XCTAssertEqual(selection.display, "12,345.60")
        XCTAssertEqual(selection.selection, NSRange(location: 1, length: 5))
        let caret = formatter.format("12345.60", selection: NSRange(location: 2, length: 0))
        XCTAssertEqual(caret.selection, NSRange(location: 3, length: 0))
        let end = formatter.format("12345.60", selection: NSRange(location: 8, length: 0))
        XCTAssertEqual(end.selection, NSRange(location: 9, length: 0))
    }

    private func day(_ key: String) throws -> SXXWCivilDate { try SXXWCivilDate(key: key) }
}
#endif
