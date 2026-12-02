#if canImport(UIKit)
import XCTest
@testable import SXXWElementsUIKit

final class MotionBehaviorTests: XCTestCase {
    @MainActor func testCheckboxVisibleStrokeBounceAndRapidReversal() {
        let box = SXXWCheckbox(label: "Check",theme: SXXWUIKitTheme()), window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844))
        mount(box,in: window)
        var now: CFTimeInterval = 0; let clock = box.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false; clock.timeSource = { now }
        var events = 0; box.onValueChanged = { _ in events += 1 }
        box.value = true; now = 0.04; clock.sampleNow()
        XCTAssertEqual(box.markProgress,0); XCTAssertGreaterThan(box.boxScale,1)
        now = 0.12; clock.sampleNow()
        let mark = box.markProgress, scale = box.boxScale
        XCTAssertGreaterThan(mark,0); XCTAssertLessThan(mark,1)
        box.value = false
        XCTAssertEqual(box.markProgress,mark,accuracy: 0.001); XCTAssertEqual(box.boxScale,scale,accuracy: 0.001)
        now = 0.4; clock.sampleNow(); XCTAssertEqual(box.markProgress,0); XCTAssertEqual(box.boxScale,1); XCTAssertEqual(events,0)
        window.isHidden = true
    }
    @MainActor func testSwitchSpringSqueezeReversalAndReduceMotionFinish() {
        let control = SXXWSwitch(accessibleName: "Switch",theme: SXXWUIKitTheme()), window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844))
        mount(control,in: window)
        var now: CFTimeInterval = 0; let clock = control.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false; clock.timeSource = { now }
        control.value = true; now = 0.099; clock.sampleNow()
        XCTAssertGreaterThan(control.thumbPosition,1); XCTAssertEqual(control.thumbWidth,21,accuracy: 0.01)
        let position = control.thumbPosition, width = control.thumbWidth
        control.value = false
        XCTAssertEqual(control.thumbPosition,position,accuracy: 0.001); XCTAssertEqual(control.thumbWidth,width,accuracy: 0.001)
        clock.reducedMotionOverride = true
        NotificationCenter.default.post(name: UIAccessibility.reduceMotionStatusDidChangeNotification,object: nil)
        XCTAssertEqual(control.thumbPosition,0); XCTAssertEqual(control.thumbWidth,18); XCTAssertFalse(clock.contains("thumb"))
        window.isHidden = true
    }
    @MainActor func testSharedSegmentIndicatorMovesAndSettlesWithoutCommittingValues() throws {
        let segmented = try SXXWSegmented(options: [SXXWElementOption(1,title: "One"),SXXWElementOption(2,title: "Longer label")],value: 1,theme: SXXWUIKitTheme())
        let window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)); mount(segmented,in: window)
        segmented.layoutIfNeeded(); let initial = try XCTUnwrap(segmented.indicatorFrame)
        var now: CFTimeInterval = 0; let clock = segmented.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false; clock.timeSource = { now }
        var events = 0; segmented.onValueChanged = { _ in events += 1 }
        segmented.value = 2; segmented.layoutIfNeeded(); now = 0.08; clock.sampleNow()
        let middle = try XCTUnwrap(segmented.indicatorFrame)
        XCTAssertNotEqual(initial,middle); XCTAssertGreaterThan(middle.width,initial.width)
        now = 0.23; clock.sampleNow(); let final = try XCTUnwrap(segmented.indicatorFrame)
        XCTAssertNotEqual(middle,final); XCTAssertEqual(events,0)
        segmented.value = nil; segmented.layoutIfNeeded(); XCTAssertNil(segmented.indicatorFrame)
        window.isHidden = true
    }
    @MainActor func testInputBorderInterpolatesWithoutReplacingEditingObject() {
        let input = SXXWInput(text: "Keep",theme: SXXWUIKitTheme()), window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844))
        mount(input,in: window); let editor = input.textField
        var now: CFTimeInterval = 0; let clock = input.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false; clock.timeSource = { now }
        let start = input.inputContainer.layer.borderColor!
        input.error = "Error"; now = 0.04; clock.sampleNow()
        let middle = input.inputContainer.layer.borderColor!
        now = 0.13; clock.sampleNow(); let end = input.inputContainer.layer.borderColor!
        XCTAssertNotEqual(start,middle); XCTAssertNotEqual(middle,end)
        XCTAssertTrue(input.textField === editor); XCTAssertEqual(input.text,"Keep")
        XCTAssertEqual(UIColor(cgColor: end),input.theme.resolve(for: input.traitCollection).color(.downNegative))
        window.isHidden = true
    }
    @MainActor func testSkeletonSharedShimmerContentMidpointAndBackgroundCleanup() {
        let theme = SXXWUIKitTheme(), content = UILabel(); content.text = "Same instance"; content.heightAnchor.constraint(equalToConstant: 24).isActive = true
        let placeholder = SXXWSkeleton(height: 24,theme: theme)
        let skeleton = SXXWSkeletonView(isLoading: true,skeleton: placeholder,content: content,theme: theme)
        let window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)); mount(skeleton,in: window)
        var now: CFTimeInterval = 0; let clock = skeleton.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false; clock.timeSource = { now }
        skeleton.animates = true; skeleton.isLoading = false; now = 0.09; clock.sampleNow()
        XCTAssertEqual(skeleton.contentProgress,0.5,accuracy: 0.01); XCTAssertEqual(content.alpha,0.5,accuracy: 0.01)
        XCTAssertTrue(content.superview === skeleton); XCTAssertTrue(placeholder.superview === skeleton)
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification,object: nil)
        XCTAssertEqual(content.alpha,1); XCTAssertNil(placeholder.superview); XCTAssertTrue(skeleton.content === content)
        XCTAssertFalse(clock.contains("content")); XCTAssertFalse(clock.contains("shimmer"))
        window.isHidden = true
    }
    @MainActor func testChildReducedMotionScopeSuppressesSharedShimmerAndResumesSamePhase() {
        let theme = SXXWUIKitTheme(), first = SXXWSkeleton(height: 16,theme: SXXWUIKitTheme()), second = SXXWSkeleton(height: 16,theme: SXXWUIKitTheme())
        let placeholders = UIStackView(arrangedSubviews: [first,second]); placeholders.axis = .vertical; placeholders.spacing = 8
        let group = SXXWSkeletonView(isLoading: true,skeleton: placeholders,content: UIView(),theme: theme)
        let window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)); mount(group,in: window)
        let clock = group.elementMotion; clock.finishAll(); clock.automaticallyTicks = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }; group.animates = true
        now = 0.35; clock.sampleNow(); XCTAssertEqual(first.shimmerPhase,second.shimmerPhase); XCTAssertNotNil(first.shimmerPhase)
        first.prefersReducedMotion = true; XCTAssertNil(first.shimmerPhase)
        now = 0.7; clock.sampleNow(); XCTAssertNil(first.shimmerPhase); XCTAssertNotNil(second.shimmerPhase)
        first.prefersReducedMotion = false; now = 0.84; clock.sampleNow()
        XCTAssertEqual(first.shimmerPhase,second.shimmerPhase); XCTAssertNotNil(first.shimmerPhase)
        XCTAssertFalse(first.elementMotion.contains("shimmer")); XCTAssertTrue(clock.contains("shimmer"))
        window.isHidden = true
    }
    @MainActor func testTabBarLabelIconAndWholeItemUnderlineShare120msTransition() throws {
        let theme = SXXWUIKitTheme(), image = UIImage(systemName: "star")!
        let bar = try SXXWTabBar(options: [SXXWElementOption(1,title: "One",image: image),SXXWElementOption(2,title: "Two",image: image)],value: 1,theme: theme)
        let window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)); mount(bar,in: window)
        let stack = try XCTUnwrap(bar.scrollView.subviews.first(where: { $0 is UIStackView }) as? UIStackView)
        let buttons = stack.arrangedSubviews.compactMap { $0 as? SXXWButton }; XCTAssertEqual(buttons.count,2)
        XCTAssertTrue(bar.isScrollable); XCTAssertTrue(bar.showDivider); XCTAssertEqual(stack.spacing,0)
        var now: CFTimeInterval = 0
        for button in buttons { button.elementMotion.finishAll(); button.elementMotion.automaticallyTicks = false; button.elementMotion.timeSource = { now } }
        let before = buttons[1].titleLabel.textColor!
        bar.value = 2; now = 0.04; buttons.forEach { $0.elementMotion.sampleNow() }
        let middle = buttons[1].titleLabel.textColor!
        let icon = try XCTUnwrap(find(UIImageView.self,in: buttons[1]))
        XCTAssertNotEqual(before,middle); XCTAssertEqual(icon.tintColor,middle)
        XCTAssertGreaterThan(buttons[1].visualUnderlineColor.cgColor.alpha,0); XCTAssertLessThan(buttons[1].visualUnderlineColor.cgColor.alpha,1)
        now = 0.13; buttons.forEach { $0.elementMotion.sampleNow() }
        XCTAssertEqual(buttons[1].titleLabel.textColor,theme.resolve(for: bar.traitCollection).color(.contentPrimary))
        XCTAssertEqual(buttons[1].visualUnderlineColor,theme.resolve(for: bar.traitCollection).color(.brandDefault))
        XCTAssertEqual(buttons[1].verticalPaddingOverride,16)
        bar.isEnabled = false; buttons.forEach { $0.elementMotion.finishAll() }
        XCTAssertEqual(buttons[1].visualUnderlineColor,theme.resolve(for: bar.traitCollection).color(.contentDisabled))
        bar.showDivider = false; XCTAssertTrue(bar.layer.sublayers?.first(where: { $0.name == "SXXWTabBarDivider" })?.isHidden == true)
        window.isHidden = true
    }
    @MainActor func testLoadingButtonShowsStaticIndicatorWhenMotionIsReduced() throws {
        let button = SXXWButton("Loading",theme: SXXWUIKitTheme()), window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)); mount(button,in: window)
        button.isLoading = true
        let spinner = try XCTUnwrap(find(UIActivityIndicatorView.self,in: button))
        XCTAssertTrue(spinner.isAnimating); button.prefersReducedMotion = true
        XCTAssertFalse(spinner.isAnimating); XCTAssertFalse(spinner.isHidden); XCTAssertFalse(button.isInteractionAvailable)
        window.isHidden = true
    }
    @MainActor private func find<Native: UIView>(_ type: Native.Type,in root: UIView) -> Native? {
        if let view = root as? Native { return view }
        for child in root.subviews { if let view = find(type,in: child) { return view } }
        return nil
    }
    func testModalAndMenuRecipesHaveDistinctIntermediateAndTerminalFrames() {
        XCTAssertEqual(SXXWModalMotionRecipe.centerDialog.entranceDuration,0.15)
        XCTAssertEqual(SXXWModalMotionRecipe.choiceSheet.entranceDuration,0.25)
        XCTAssertEqual(SXXWModalMotionRecipe.panel.exitDuration,0.18)
        let center = SXXWModalMotionRecipe.centerDialog.sample(entering: true,fraction: 0.5)
        let sheet = SXXWModalMotionRecipe.panel.sample(entering: true,fraction: 0.5)
        XCTAssertEqual(center.offset,0); XCTAssertGreaterThan(center.opacity,0); XCTAssertLessThan(center.opacity,1)
        XCTAssertGreaterThan(sheet.offset,0); XCTAssertLessThan(sheet.offset,1)
        let first = SXXWMenuMotionTiming.sample(entering: true,fraction: 0.3,count: 3)
        XCTAssertGreaterThan(first.width,first.height); XCTAssertGreaterThan(first.rows[0],first.rows[1])
        let end = SXXWMenuMotionTiming.sample(entering: true,fraction: 1,count: 3)
        XCTAssertEqual(end.opacity,1); XCTAssertEqual(end.rows,[1,1,1])
    }
    @MainActor private func mount(_ view: UIView,in window: UIWindow) {
        let controller = UIViewController(); controller.view.addSubview(view); let height = view.intrinsicContentSize.height
        view.frame = CGRect(x: 20,y: 100,width: 350,height: height > 0 ? height : 80)
        window.rootViewController = controller; window.makeKeyAndVisible(); controller.view.layoutIfNeeded()
    }
}
#endif
