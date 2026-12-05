#if canImport(UIKit)
import XCTest
@testable import SXXWElementsUIKit

final class P1ControlTests: XCTestCase {
    @MainActor func testNumberActionImageChangesOnlyTheExistingActionAndKeepsEditor() throws {
        let number = SXXWNumberInput(text: "1234.50",theme: SXXWUIKitTheme()),editor = number.input.textField,button = number.actionButton
        var calls = 0; number.onAction = { calls += 1 }; number.actionTitle = "Fill example"
        let textHugging = button.contentHuggingPriority(for: .horizontal),textCompression = button.contentCompressionResistancePriority(for: .horizontal)
        number.frame = CGRect(x: 0,y: 0,width: 320,height: 60); number.layoutIfNeeded()
        number.actionImage = UIImage(systemName: "ellipsis"); number.layoutIfNeeded(); button.layoutIfNeeded()
        XCTAssertTrue(number.input.textField === editor); XCTAssertTrue(number.actionButton === button)
        XCTAssertTrue(button.titleLabel.isHidden); XCTAssertEqual(button.accessibilityLabel,"Fill example")
        XCTAssertLessThan(button.visualFrame.width,button.bounds.width); XCTAssertGreaterThanOrEqual(button.bounds.width,44)
        button.activate(); XCTAssertEqual(calls,1); XCTAssertEqual(number.text,"1234.50")
        number.actionTitle = "  "; XCTAssertEqual(button.accessibilityLabel,"Input action"); XCTAssertTrue(number.input.textField === editor); number.actionTitle = "Fill example"
        number.actionImage = nil; number.layoutIfNeeded()
        XCTAssertEqual(button.contentHuggingPriority(for: .horizontal),textHugging); XCTAssertEqual(button.contentCompressionResistancePriority(for: .horizontal),textCompression)
        XCTAssertFalse(button.titleLabel.isHidden); XCTAssertEqual(button.title,"Fill example"); XCTAssertTrue(number.input.textField === editor)
        number.isEnabled = false; button.activate(); XCTAssertEqual(calls,1)
    }

    @MainActor func testManualP1LeavesKeepNaturalSizeThroughUIKitFitting() throws {
        let theme = SXXWUIKitTheme(),slider = try SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "Slider",theme: theme)
        slider.labels = ["0","2.5","5","7.5","10"]
        let linear = try SXXWValueProgress(value: 0.25,accessibleName: "Linear",theme: theme),circle = try SXXWValueProgress(value: 0.25,shape: .circular,accessibleName: "Circle",theme: theme)
        let count = SXXWCountBadge(count: 1,accessibleName: "Count",theme: theme),dot = SXXWCountBadge(mode: .dot,accessibleName: "Dot",theme: theme)
        for view: UIView in [slider,linear,circle,count,dot] {
            let natural = view.intrinsicContentSize,compressed = view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            XCTAssertEqual(compressed,natural); XCTAssertGreaterThan(compressed.width,0); XCTAssertGreaterThan(compressed.height,0)
            let fit = view.systemLayoutSizeFitting(CGSize(width: 310,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel)
            XCTAssertEqual(fit.width,310); XCTAssertEqual(fit.height,natural.height); XCTAssertEqual(view.sizeThatFits(CGSize(width: 310,height: 10000)).height,natural.height)
        }
        slider.frame.size = slider.systemLayoutSizeFitting(CGSize(width: 310,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel); slider.layoutIfNeeded()
        XCTAssertGreaterThanOrEqual(slider.bounds.height,44)
        for label in slider.subviews.compactMap({ $0 as? UILabel }) { XCTAssertLessThanOrEqual(label.frame.maxY,slider.bounds.height+0.01) }
        count.count = 0; XCTAssertEqual(count.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize),.zero)
    }
    func testDecimalKeyboardStepsStrictlyReachAdjacentGrid() throws {
        let scale = try SXXWSliderConfiguration(minimum: 0.1,maximum: 1,step: 0.1),current = try scale.normalized(0.3)
        let down = scale.adjacent(current,direction: -1),up = scale.adjacent(current,direction: 1)
        XCTAssertEqual(down,0.2,accuracy: 1e-14); XCTAssertLessThan(down,current)
        XCTAssertEqual(up,0.4,accuracy: 1e-14); XCTAssertGreaterThan(up,current)
    }

    @MainActor func testSliderTrackTapHostInvalidationDoesNotAppendEnd() throws {
        for deactivate in [true,false] {
            let slider = try SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "Slider",theme: SXXWUIKitTheme())
            slider.frame = CGRect(x: 0,y: 0,width: 300,height: 46); var events: [String] = []
            slider.onStart = { _ in events.append("start") }
            slider.onValueChanged = { _ in events.append("change"); if deactivate { slider.isActive = false } else { slider.setConfiguration(try! .init(minimum: 0,maximum: 20)) } }
            slider.onEnd = { _ in events.append("end") }; slider.onCancel = { _ in events.append("cancel") }
            XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 240,y: 20))); slider.endUserInteraction(at: CGPoint(x: 240,y: 20))
            XCTAssertEqual(events,["start","change"],"Host invalidation is silent and terminates the old request")
            XCTAssertFalse(slider.isUserTracking)
        }
    }

    @MainActor func testIdleSliderDeactivationStopsAnAlreadyRunningPositionClock() throws {
        let slider = try SXXWSlider(value: 0,configuration: .init(minimum: 0,maximum: 10),accessibleName: "Slider",theme: SXXWUIKitTheme())
        let window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)),host = UIViewController()
        window.rootViewController = host; window.makeKeyAndVisible(); host.view.addSubview(slider); slider.frame = CGRect(x: 20,y: 100,width: 300,height: 46)
        defer { slider.removeFromSuperview(); window.isHidden = true; window.rootViewController = nil }
        let clock = slider.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }
        try slider.setValue(10); now = 0.06; clock.sampleNow(); XCTAssertTrue(clock.contains("sliderPosition")); XCTAssertGreaterThan(slider.presentedFraction,0); XCTAssertLessThan(slider.presentedFraction,1)
        slider.isActive = false
        XCTAssertFalse(clock.contains("sliderPosition")); XCTAssertEqual(slider.presentedFraction,1)
    }
    @MainActor func testRadioControlledIdentityDisabledMissingAndReselection() throws {
        let theme = SXXWUIKitTheme(),options = [SXXWElementOption(1,title: "One"),.init(2,title: "Two",isEnabled: false),.init(3,title: "Three")]
        let radio = try SXXWRadioGroup(options: options,value: 99,theme: theme)
        var changes: [Int] = [],reselects: [Int] = []; radio.onValueChanged = { changes.append($0) }; radio.onReselect = { reselects.append($0) }
        XCTAssertFalse(radio.radios.contains { $0.isSelectedValue }); radio.activate(2); XCTAssertTrue(changes.isEmpty)
        radio.activate(1); XCTAssertEqual(changes,[1]); XCTAssertEqual(radio.value,99)
        radio.value = 1; radio.activate(1); XCTAssertEqual(reselects,[1]); radio.moveSelection(1); XCTAssertEqual(changes,[1,3])
        try radio.setOptions(options.reversed()); XCTAssertEqual(radio.value,1); XCTAssertEqual(changes,[1,3])
        XCTAssertThrowsError(try radio.setOptions([options[0],options[0]])); XCTAssertEqual(radio.options.count,3)
        try radio.setOptions([]); XCTAssertTrue(radio.isHidden); XCTAssertEqual(radio.intrinsicContentSize,.zero)
    }

    @MainActor func testMixedCycleKeepsBoolCheckboxContractAndRejectsHostValue() {
        let theme = SXXWUIKitTheme(),checkbox = SXXWMixedCheckbox(value: .mixed,label: "Mixed",theme: theme)
        XCTAssertEqual(SXXWCheckboxState.unchecked.next,.checked); XCTAssertEqual(SXXWCheckboxState.checked.next,.mixed); XCTAssertEqual(SXXWCheckboxState.mixed.next,.unchecked)
        var states: [SXXWCheckboxState] = []; checkbox.onValueChanged = { states.append($0) }; checkbox.activate(); XCTAssertEqual(states,[.unchecked]); XCTAssertEqual(checkbox.value,.mixed)
        XCTAssertEqual(checkbox.accessibilityValue,"Mixed"); checkbox.isEnabled = false; checkbox.activate(); XCTAssertEqual(states,[.unchecked])
        let original = SXXWCheckbox(value: false,label: "Bool",theme: theme); var bools: [Bool] = []; original.onValueChanged = { bools.append($0) }; original.activate(); XCTAssertEqual(bools,[true]); XCTAssertFalse(original.value)
    }

    @MainActor func testSliderRequestsHaveOneTerminalAndSilentConfigurationCleanup() throws {
        let slider = try SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "Slider",theme: SXXWUIKitTheme())
        slider.frame = CGRect(x: 0,y: 0,width: 300,height: 46); var events: [String] = []
        slider.onStart = { events.append("start:\($0)") }; slider.onValueChanged = { events.append("change:\($0)") }; slider.onEnd = { events.append("end:\($0)") }; slider.onCancel = { events.append("cancel:\($0)") }
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 92,y: 20))); slider.continueUserInteraction(at: CGPoint(x: 295,y: 20)); slider.continueUserInteraction(at: CGPoint(x: 295,y: 20)); slider.endUserInteraction(at: CGPoint(x: 295,y: 20))
        XCTAssertEqual(events,["start:3.0","change:10.0","end:10.0"]); XCTAssertEqual(slider.value,3); XCTAssertEqual(slider.presentedFraction,0.3,accuracy: 0.0001)
        events = []; XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 92,y: 20))); slider.continueUserInteraction(at: CGPoint(x: 179,y: 20)); slider.endUserInteraction(at: .zero,cancelled: true)
        XCTAssertEqual(events,["start:3.0","change:6.0","cancel:6.0"])
        events = []; XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 92,y: 20))); slider.isActive = false; XCTAssertEqual(events,["start:3.0"]); XCTAssertFalse(slider.isUserTracking)
        try slider.setValue(9); XCTAssertEqual(events,["start:3.0"]); slider.setConfiguration(try .init(minimum: 0,maximum: 20)); XCTAssertEqual(events,["start:3.0"])
    }

    @MainActor func testSliderThumbReleaseSamplesBothEndpointsAfterLastMove() throws {
        let configuration = try SXXWSliderConfiguration(minimum: 0,maximum: 10,step: 3)
        for (initial, interim, endpoint) in [(3.0,6.0,10.0), (6.0,3.0,0.0)] {
            let slider = try SXXWSlider(value: initial,configuration: configuration,accessibleName: "Slider",theme: SXXWUIKitTheme())
            slider.frame = CGRect(x: 0,y: 0,width: 300,height: 46)
            func point(_ value: Double) -> CGPoint { CGPoint(x: 5+290*configuration.fraction(value),y: 20) }
            var events: [String] = []
            slider.onStart = { events.append("start:\($0)") }
            slider.onValueChanged = { events.append("change:\($0)") }
            slider.onEnd = { events.append("end:\($0)") }
            slider.onCancel = { events.append("cancel:\($0)") }

            XCTAssertTrue(slider.beginUserInteraction(at: point(initial)))
            slider.continueUserInteraction(at: point(interim))
            slider.endUserInteraction(at: point(endpoint))

            XCTAssertEqual(events,["start:\(initial)","change:\(interim)","change:\(endpoint)","end:\(endpoint)"])
            XCTAssertEqual(slider.value,initial)
            XCTAssertFalse(slider.isUserTracking)
        }
    }

    @MainActor func testSliderStationaryThumbAndMissingReleaseKeepLastRequest() throws {
        let configuration = try SXXWSliderConfiguration(minimum: 0,maximum: 10)
        let slider = try SXXWSlider(value: 3,configuration: configuration,accessibleName: "Slider",theme: SXXWUIKitTheme())
        slider.frame = CGRect(x: 0,y: 0,width: 300,height: 46)
        var events: [String] = []
        slider.onValueChanged = { events.append("change:\($0)") }
        slider.onEnd = { events.append("end:\($0)") }
        let insideThumb = CGPoint(x: 104,y: 20)
        XCTAssertTrue(slider.beginUserInteraction(at: insideThumb))
        slider.endUserInteraction(at: insideThumb)
        XCTAssertEqual(events,["end:3.0"])

        events.removeAll()
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 92,y: 20)))
        slider.continueUserInteraction(at: CGPoint(x: 150,y: 20))
        slider.endTracking(nil,with: nil)
        XCTAssertEqual(events,["change:5.0","end:5.0"])
    }

    @MainActor func testSliderThumbReleaseUsesCurrentTrackWidth() throws {
        let slider = try SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "Slider",theme: SXXWUIKitTheme())
        slider.frame = CGRect(x: 0,y: 0,width: 300,height: 46)
        var changes: [Double] = [], ends: [Double] = []
        slider.onValueChanged = { changes.append($0) }
        slider.onEnd = { ends.append($0) }
        let release = CGPoint(x: 179,y: 20)
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 92,y: 20)))
        slider.continueUserInteraction(at: release)
        slider.frame.size.width = 184
        slider.endUserInteraction(at: release)
        XCTAssertEqual(changes,[6,10])
        XCTAssertEqual(ends,[10])
    }

    @MainActor func testSliderThumbReleaseCannotBeInterruptedByNestedAccessibilityStep() throws {
        let slider = try SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "Slider",theme: SXXWUIKitTheme())
        slider.frame = CGRect(x: 0,y: 0,width: 300,height: 46)
        var events: [String] = []
        slider.onStart = { events.append("start:\($0)") }
        slider.onValueChanged = { [weak slider] value in
            events.append("change:\(value)")
            if value == 10 { slider?.accessibilityIncrement() }
        }
        slider.onEnd = { events.append("end:\($0)") }
        XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: 92,y: 20)))
        slider.continueUserInteraction(at: CGPoint(x: 179,y: 20))
        slider.endUserInteraction(at: CGPoint(x: 295,y: 20))
        XCTAssertEqual(events,["start:3.0","change:6.0","change:10.0","end:10.0"])
        XCTAssertFalse(slider.isUserTracking)

        events.removeAll()
        slider.accessibilityIncrement()
        XCTAssertEqual(events,["start:3.0","change:6.0","end:6.0"])
    }

    @MainActor func testProgressClampingAndCountModesDoNotOwnBusinessState() throws {
        let theme = SXXWUIKitTheme(),progress = try SXXWValueProgress(value: 2,accessibleName: "Progress",theme: theme)
        XCTAssertEqual(progress.value,1); XCTAssertEqual(progress.accessibilityValue,"100%")
        try progress.setValue(-1); XCTAssertEqual(progress.value,0); XCTAssertEqual(progress.presentedValue,0)
        XCTAssertThrowsError(try progress.setValue(.nan)); XCTAssertEqual(progress.value,0)
        try progress.setValue(nil); XCTAssertNil(progress.accessibilityValue); XCTAssertFalse(progress.elementMotion.contains("progressIndeterminate"))
        let badge = SXXWCountBadge(count: 0,accessibleName: "Count",theme: theme); XCTAssertTrue(badge.isHidden)
        badge.showsZero = true; XCTAssertFalse(badge.isHidden); XCTAssertEqual(badge.label.text,"0")
        badge.count = 100; XCTAssertEqual(badge.label.text,"99+"); XCTAssertEqual(badge.accessibilityValue,"100")
        badge.mode = .dot; badge.count = 0; badge.showsZero = false; XCTAssertFalse(badge.isHidden); XCTAssertTrue(badge.label.isHidden); XCTAssertEqual(badge.intrinsicContentSize,CGSize(width: 8,height: 8))
    }

    @MainActor func testNumberLocaleUpdatePreservesCanonicalEditorAndSelection() throws {
        let number = SXXWNumberInput(text: "1234.50",theme: SXXWUIKitTheme()),field = number.input.textField
        let from = try XCTUnwrap(field.position(from: field.beginningOfDocument,offset: 2)),to = try XCTUnwrap(field.position(from: field.beginningOfDocument,offset: 5))
        field.selectedTextRange = field.textRange(from: from,to: to)
        let supportsAffinity = field.responds(to: NSSelectorFromString("selectionAffinity")) && field.responds(to: NSSelectorFromString("setSelectionAffinity:"))
        if supportsAffinity { field.selectionAffinity = .backward }
        var events: [String] = []; number.onTextChanged = { events.append($0) }
        number.numberFormat = .init(groupSeparator: ".",decimalSeparator: ",")
        XCTAssertTrue(number.input.textField === field); XCTAssertEqual(number.text,"1234.50"); XCTAssertEqual(number.input.text,"1.234,50"); XCTAssertEqual(number.input.selectedOffsets,NSRange(location: 2,length: 3)); XCTAssertTrue(events.isEmpty)
        if supportsAffinity { XCTAssertEqual(field.selectionAffinity,.backward) }
        let backwards = SXXWInputNumberFormat().format("12345.60",baseOffset: 5,extentOffset: 1)
        XCTAssertEqual(backwards.baseOffset,6); XCTAssertEqual(backwards.extentOffset,1)
        field.text = "12345,60"; number.editingChanged(); XCTAssertEqual(number.text,"12345.60"); XCTAssertEqual(number.input.text,"12.345,60"); XCTAssertEqual(events,["12345.60"])
        number.isReadOnly = true; number.editingChanged(); XCTAssertEqual(events,["12345.60"])
    }

    @MainActor func testNumberLocaleUpdatePreservesBothSidesOfGroupingSeparator() throws {
        let number = SXXWNumberInput(text: "1234.50",theme: SXXWUIKitTheme())
        let field = number.input.textField
        var events: [String] = []
        number.onTextChanged = { events.append($0) }
        for range in [NSRange(location: 1,length: 0), NSRange(location: 2,length: 0), NSRange(location: 1,length: 1)] {
            let start = try XCTUnwrap(field.position(from: field.beginningOfDocument,offset: range.location))
            let end = try XCTUnwrap(field.position(from: field.beginningOfDocument,offset: NSMaxRange(range)))
            field.selectedTextRange = try XCTUnwrap(field.textRange(from: start,to: end))
            number.numberFormat = .init(groupSeparator: ".",decimalSeparator: ",")
            XCTAssertEqual(field.text,"1.234,50")
            XCTAssertEqual(number.input.selectedOffsets,range)
            number.numberFormat = .init()
            XCTAssertEqual(field.text,"1,234.50")
            XCTAssertEqual(number.input.selectedOffsets,range)
        }
        XCTAssertTrue(number.setText("2234.50"))
        XCTAssertEqual(field.text,"2,234.50")
        XCTAssertEqual(number.input.selectedOffsets,NSRange(location: 1,length: 1))
        XCTAssertTrue(number.input.textField === field)
        XCTAssertEqual(number.text,"2234.50")
        XCTAssertTrue(events.isEmpty)
    }

    @MainActor func testDateDraftObserverReportsOnlyChangesAndSameDayRangeCompletes() throws {
        let theme = SXXWUIKitTheme(), day = try SXXWCivilDate(key: "2026-12-03")
        let single = SXXWDateCalendar(date: nil,initialMonth: day,confirmTitle: "Confirm",cancelTitle: "Cancel",theme: theme)
        var singleEvents = 0
        single.onDraftChanged = { singleEvents += 1 }
        single.select(day)
        single.select(day)
        XCTAssertEqual(single.draft.start, day)
        XCTAssertEqual(singleEvents, 1)

        let range = SXXWDateCalendar(range: nil,initialMonth: day,confirmTitle: "Confirm",cancelTitle: "Cancel",theme: theme)
        var rangeEvents = 0
        range.onDraftChanged = { rangeEvents += 1 }
        range.select(day)
        XCTAssertFalse(range.draft.canConfirm)
        range.select(day)
        XCTAssertEqual(range.draft.end, day)
        XCTAssertTrue(range.draft.canConfirm)
        XCTAssertEqual(rangeEvents, 2)
    }

    @MainActor func testInputPairWrapPreservesBothEditorObjects() {
        let pair = SXXWInputPair(first: "Left",second: "Right",theme: SXXWUIKitTheme()),first = pair.firstInput.textField,second = pair.secondInput.textField
        pair.frame = CGRect(x: 0,y: 0,width: 400,height: 200); pair.layoutIfNeeded()
        XCTAssertEqual(pair.firstInput.frame.width,240); XCTAssertEqual(pair.secondInput.frame.width,96); XCTAssertEqual(pair.secondInput.frame.minX,248); XCTAssertEqual(pair.secondInput.frame.minY,0)
        pair.frame.size.width = 300; pair.setNeedsLayout(); pair.layoutIfNeeded()
        XCTAssertEqual(pair.firstInput.frame.width,240); XCTAssertEqual(pair.secondInput.frame.width,96); XCTAssertEqual(pair.secondInput.frame.minY,pair.firstInput.frame.maxY+8)
        XCTAssertTrue(pair.firstInput.textField === first); XCTAssertTrue(pair.secondInput.textField === second); XCTAssertEqual(first.text,"Left"); XCTAssertEqual(second.text,"Right")
    }
}
#endif
