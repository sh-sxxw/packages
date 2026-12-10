#if canImport(UIKit)
import XCTest
import UIKit
@testable import SXXWElementsUIKit
#if canImport(SwiftUI)
import SwiftUI
@testable import SXXWElementsSwiftUI
#endif

final class GlassTabBarTests: XCTestCase {
    @MainActor func testValidationAndAtomicListReduction() throws {
        let theme = SXXWUIKitTheme(), tabs = makeTabs()
        XCTAssertThrowsError(try SXXWLiquidGlassTabBar(tabs: [],selectedIndex: 0,theme: theme)) { XCTAssertEqual($0 as? SXXWGlassTabBarError,.emptyTabs) }
        XCTAssertThrowsError(try SXXWLiquidGlassTabBar(tabs: tabs,selectedIndex: 4,theme: theme)) { XCTAssertEqual($0 as? SXXWGlassTabBarError,.invalidSelectedIndex(4)) }
        XCTAssertThrowsError(try SXXWLiquidGlassTabBar(tabs: [.init(icon: UIImage(),label: " ")],selectedIndex: 0,theme: theme)) { XCTAssertEqual($0 as? SXXWGlassTabBarError,.emptyAccessibleName(0)) }
        let bar = try SXXWLiquidGlassTabBar(tabs: tabs,selectedIndex: 3,theme: theme)
        XCTAssertThrowsError(try bar.setTabs([tabs[0]],selectedIndex: 1))
        XCTAssertEqual(bar.tabs.count,4); XCTAssertEqual(bar.selectedIndex,3)
        try bar.setTabs([tabs[0]],selectedIndex: 0)
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: SXXWLiquidGlassTabBar.extent); bar.layoutIfNeeded()
        XCTAssertEqual(bar.tabs.count,1); XCTAssertEqual(bar.selectedIndex,0)
        XCTAssertEqual(bar.indicatorAlignment,0); XCTAssertEqual(accessibleControls(in: bar).count,1)
        XCTAssertEqual(bar.indicatorFrame.width,342,accuracy: 0.001)
    }

    @MainActor func testClassicGeometryAndRtlHitMapping() async throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: SXXWLiquidGlassTabBar.extent); bar.layoutIfNeeded()
        XCTAssertEqual(SXXWLiquidGlassTabBar.extent, 88)
        XCTAssertEqual(bar.intrinsicContentSize.height,88,accuracy: 0.001)
        XCTAssertEqual(bar.barFrame,CGRect(x: 20,y: 20,width: 350,height: 64))
        XCTAssertEqual(bar.bounds.maxY - bar.barFrame.maxY, 4, accuracy: 0.001)
        XCTAssertEqual(bar.indicatorFrame,CGRect(x: 24,y: 24,width: 85.5,height: 56))
        XCTAssertEqual(bar.contentScales,[1,1,1,1])
        bar.semanticContentAttribute = .forceRightToLeft; bar.setNeedsLayout(); bar.layoutIfNeeded()
        XCTAssertEqual(bar.indicatorAlignment,1)
        XCTAssertEqual(bar.indicatorFrame.minX,280.5,accuracy: 0.001)
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        bar.beginInteraction(at: CGPoint(x: 10,y: 32))
        XCTAssertTrue(requested.isEmpty); XCTAssertEqual(bar.indicatorAlignment,1)
        bar.endInteraction(at: CGPoint(x: 10,y: 32))
        XCTAssertEqual(requested,[3]); XCTAssertEqual(bar.selectedIndex,0)
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertEqual(bar.indicatorAlignment,1)
    }

    @MainActor func testProgrammaticSyncReselectAccessibilityAndDisabled() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        bar.selectedIndex = 1; XCTAssertTrue(requested.isEmpty)
        let controls = accessibleControls(in: bar)
        XCTAssertEqual(controls.map(\.accessibilityLabel),["首页","发现","消息","我的"])
        XCTAssertTrue(controls[1].accessibilityTraits.contains(.selected)); XCTAssertFalse(controls[0].accessibilityTraits.contains(.selected))
        XCTAssertTrue(controls[1].accessibilityActivate()); XCTAssertEqual(requested,[1])
        bar.onSelected = { [weak bar] in requested.append($0); bar?.selectedIndex = $0 }
        XCTAssertTrue(controls[2].accessibilityActivate()); XCTAssertEqual(bar.selectedIndex,2)
        XCTAssertEqual(requested,[1,2])
        bar.isEnabled = false
        XCTAssertFalse(controls[2].accessibilityActivate()); XCTAssertTrue(controls[2].accessibilityTraits.contains(.notEnabled))
        bar.beginInteraction(at: CGPoint(x: 10,y: 32)); bar.endInteraction(at: CGPoint(x: 10,y: 32))
        XCTAssertFalse(bar.isInteracting); XCTAssertEqual(requested,[1,2])
    }

    @MainActor func testTapStartsSlideAndIconCrossfadeOnlyAfterCommit() throws {
        let icon = try XCTUnwrap(UIImage(systemName: "circle"))
        let selectedIcon = try XCTUnwrap(UIImage(systemName: "circle.fill"))
        let tabs = makeTabs().map { SXXWLiquidGlassTab(icon: icon, label: $0.label, selectedIcon: selectedIcon) }
        let bar = try SXXWLiquidGlassTabBar(tabs: tabs, selectedIndex: 0, materialMode: .opaque, theme: SXXWUIKitTheme())
        let window = mount(bar)
        defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion
        clock.finishAll()
        clock.automaticallyTicks = false
        clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0
        clock.timeSource = { now }
        var requested: [Int] = []
        bar.onSelected = { [weak bar] index in
            requested.append(index)
            bar?.selectedIndex = index
        }

        let destination = CGPoint(x: 303.25, y: 32)
        bar.beginInteraction(at: destination)
        now = 0.15
        clock.sampleNow()
        XCTAssertGreaterThan(bar.pressIntensity, 0)
        XCTAssertTrue(requested.isEmpty)
        XCTAssertFalse(clock.contains("glass.position"))
        XCTAssertEqual(bar.indicatorAlignment, -1)
        XCTAssertEqual(bar.selectedIconFractions, [1, 0, 0, 0])

        bar.endInteraction(at: destination)
        XCTAssertEqual(requested, [3])
        XCTAssertEqual(bar.selectedIndex, 3)
        XCTAssertEqual(bar.indicatorAlignment, -1)
        XCTAssertEqual(bar.selectedIconFractions, [1, 0, 0, 0])

        now = 0.21
        let rendersBeforeSample = bar.animationRenderCount
        clock.sampleNow()
        XCTAssertEqual(bar.animationRenderCount - rendersBeforeSample, 1)
        XCTAssertGreaterThan(bar.indicatorAlignment, -1)
        XCTAssertLessThan(bar.indicatorAlignment, 1)
        let fractions = bar.selectedIconFractions
        XCTAssertEqual(fractions.count, tabs.count)
        let outgoing = try XCTUnwrap(fractions.first)
        let incoming = try XCTUnwrap(fractions.last)
        XCTAssertGreaterThan(outgoing, 0)
        XCTAssertLessThan(outgoing, 1)
        XCTAssertGreaterThan(incoming, 0)
        XCTAssertLessThan(incoming, 1)

        let positionBeforeReversal = bar.indicatorAlignment
        let velocityBeforeReversal = bar.alignmentVelocity
        let origin = CGPoint(x: 46.75, y: 32)
        bar.beginInteraction(at: origin)
        bar.endInteraction(at: origin)
        XCTAssertEqual(requested, [3, 0])
        XCTAssertEqual(bar.indicatorAlignment, positionBeforeReversal, accuracy: 0.001)
        XCTAssertEqual(bar.alignmentVelocity, velocityBeforeReversal, accuracy: 0.001)
        XCTAssertEqual(bar.selectedIconFractions, fractions)

        now = 0.27
        clock.sampleNow()
        XCTAssertGreaterThan(try XCTUnwrap(bar.selectedIconFractions.first), outgoing)
        XCTAssertLessThan(try XCTUnwrap(bar.selectedIconFractions.last), incoming)

        now = 2
        clock.sampleNow()
        XCTAssertEqual(bar.indicatorAlignment, -1)
        XCTAssertEqual(bar.selectedIconFractions, [1, 0, 0, 0])
        XCTAssertEqual(requested, [3, 0])
    }

    @MainActor func testPresentedSelectionDeliversAfterCapsuleAndIconsRender() async throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(withAlternateIcons: true), selectedIndex: 0, materialMode: .opaque, theme: SXXWUIKitTheme())
        let window = mount(bar)
        defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion
        clock.finishAll()
        clock.automaticallyTicks = false
        clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0
        clock.timeSource = { now }
        let initialFrame = bar.indicatorFrame
        let initialIcons = bar.selectedIconFractions
        var delivered: [Int] = []

        bar.presentSelection(2) { index in
            delivered.append(index)
            XCTAssertNil(bar.pendingPresentationIndex)
            XCTAssertEqual(bar.selectedIndex, 0)
            XCTAssertGreaterThan(bar.indicatorFrame.minX, initialFrame.minX)
            XCTAssertLessThan(bar.selectedIconFractions[0], initialIcons[0])
            XCTAssertGreaterThan(bar.selectedIconFractions[2], initialIcons[2])
            bar.selectedIndex = index
        }
        XCTAssertEqual(bar.pendingPresentationIndex, 2)
        clock.sampleNow()
        XCTAssertTrue(delivered.isEmpty)
        XCTAssertEqual(bar.indicatorFrame, initialFrame)
        XCTAssertEqual(bar.selectedIconFractions, initialIcons)

        now = 0.0001
        clock.sampleNow()
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertTrue(delivered.isEmpty)

        now = 0.045
        let rendersBeforeCue = bar.animationRenderCount
        clock.sampleNow()
        XCTAssertEqual(bar.animationRenderCount - rendersBeforeCue, 1)
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertTrue(delivered.isEmpty)
        let firstFrame = bar.indicatorFrame
        let firstIcons = bar.selectedIconFractions
        XCTAssertGreaterThan(firstFrame.midX - initialFrame.midX, 1)
        XCTAssertGreaterThan(firstIcons[2], 0.03)
        XCTAssertLessThan(firstIcons[2], 1)

        now = 0.061
        let rendersBeforeDelivery = bar.animationRenderCount
        clock.sampleNow()
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertEqual(delivered, [2])
        XCTAssertEqual(bar.selectedIndex, 2)
        XCTAssertEqual(bar.animationRenderCount - rendersBeforeDelivery, 1)
        XCTAssertGreaterThan(bar.indicatorFrame.minX, firstFrame.minX)
        XCTAssertGreaterThan(bar.selectedIconFractions[2], firstIcons[2])

        now = 0.105
        clock.sampleNow()
        XCTAssertEqual(delivered, [2])
    }

    @MainActor func testPresentedSelectionReplacesPendingTargetAndCanBeCancelledMidflight() async throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(withAlternateIcons: true), selectedIndex: 0, theme: SXXWUIKitTheme())
        let window = mount(bar)
        defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion
        clock.finishAll()
        clock.automaticallyTicks = false
        clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0
        clock.timeSource = { now }
        var delivered: [Int] = []
        let accept: (Int) -> Void = { index in
            delivered.append(index)
            bar.selectedIndex = index
        }

        bar.presentSelection(3, onFirstFrame: accept)
        now = 0.045
        clock.sampleNow()
        now = 0.061
        clock.sampleNow()
        let firstRequestFrame = bar.indicatorFrame
        let firstRequestIcons = bar.selectedIconFractions
        bar.presentSelection(1, onFirstFrame: accept)
        XCTAssertEqual(bar.pendingPresentationIndex, 1)
        XCTAssertEqual(bar.indicatorFrame, firstRequestFrame)
        XCTAssertEqual(bar.selectedIconFractions, firstRequestIcons)
        XCTAssertEqual(bar.selectedIndex, 0)
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertTrue(delivered.isEmpty)
        now = 0.115
        clock.sampleNow()
        now = 0.131
        clock.sampleNow()
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertEqual(delivered, [1])
        XCTAssertLessThan(bar.selectedIconFractions[3], firstRequestIcons[3])
        let beforeRetarget = bar.indicatorFrame
        let beforeRetargetIcons = bar.selectedIconFractions

        bar.presentSelection(0, onFirstFrame: accept)
        XCTAssertEqual(bar.indicatorFrame, beforeRetarget)
        XCTAssertEqual(bar.selectedIconFractions, beforeRetargetIcons)
        bar.cancelPendingPresentation()
        XCTAssertNil(bar.pendingPresentationIndex)
        now = 2
        clock.sampleNow()
        XCTAssertEqual(delivered, [1])
        XCTAssertEqual(bar.selectedIndex, 1)
        XCTAssertEqual(bar.selectedIconFractions, [0, 1, 0, 0])
    }

    @MainActor func testMovingPillPressProximityAndVelocityContinuousReversal() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        let window = mount(bar); defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        bar.selectedIndex = 3; now = 0.04; clock.sampleNow()
        XCTAssertGreaterThan(bar.indicatorAlignment,-1); XCTAssertLessThan(bar.indicatorAlignment,1)
        let position = bar.indicatorAlignment, velocity = bar.alignmentVelocity
        bar.selectedIndex = 0
        XCTAssertEqual(bar.indicatorAlignment,position,accuracy: 0.000001)
        XCTAssertEqual(bar.alignmentVelocity,velocity,accuracy: 0.000001)
        now = 1.2; clock.sampleNow()
        now = 2.2; clock.sampleNow()
        XCTAssertEqual(bar.indicatorAlignment,-1); XCTAssertEqual(bar.pressIntensity,0); XCTAssertTrue(requested.isEmpty)
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); now = 2.35; clock.sampleNow()
        XCTAssertTrue(requested.isEmpty)
        XCTAssertGreaterThan(bar.pressIntensity,0); XCTAssertLessThanOrEqual(bar.contentScales[0],1.15)
        XCTAssertGreaterThan(bar.contentScales[0],1); XCTAssertEqual(bar.contentScales[3],1)
        XCTAssertGreaterThan(bar.indicatorFrame.height,56)
        // A layout pass must preserve transformed geometry while pressed.
        let scale = bar.contentScales[0]; bar.setNeedsLayout(); bar.layoutIfNeeded()
        XCTAssertEqual(bar.contentScales[0],scale,accuracy: 0.000001)
        bar.endInteraction(at: CGPoint(x: 46,y: 32)); now = 3.5; clock.sampleNow()
        XCTAssertEqual(requested,[0]); XCTAssertEqual(bar.contentScales,[1,1,1,1])
        XCTAssertFalse(clock.contains("glass.intensity")); XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testSameTargetDragReleaseChangesSpringProfileWithoutJumping() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        let window = mount(bar); defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        var requested: [Int] = []
        bar.onSelected = { [weak bar] index in requested.append(index); bar?.selectedIndex = index }
        // The last tab's exact center maps to alignment 1 for both tracking
        // and release, so changing only the target cannot detect this handoff.
        let start = CGPoint(x: 46.75,y: 32), target = CGPoint(x: 303.25,y: 32)
        bar.beginInteraction(at: start)
        now = 0.5; bar.moveInteraction(to: target)
        let tracking = SXXWGlassSpring(from: -1,to: 1,velocity: 0,response: 0.15,bounce: 0.14)
        now = 0.525; clock.sampleNow(); bar.moveInteraction(to: target)
        now = 0.55; clock.sampleNow()
        let trackingSample = tracking.sample(fraction: CGFloat(0.05/tracking.lifetime))
        XCTAssertEqual(bar.indicatorAlignment,trackingSample.value,accuracy: 0.000001)
        XCTAssertEqual(bar.alignmentVelocity,trackingSample.velocity,accuracy: 0.000001)
        XCTAssertTrue(requested.isEmpty)
        let value = bar.indicatorAlignment, velocity = bar.alignmentVelocity, frame = bar.indicatorFrame
        bar.endInteraction(at: target)
        XCTAssertEqual(bar.indicatorAlignment,value,accuracy: 0.000001)
        XCTAssertEqual(bar.alignmentVelocity,velocity,accuracy: 0.000001)
        XCTAssertEqual(bar.indicatorFrame.midX,frame.midX,accuracy: 0.000001)
        XCTAssertEqual(bar.indicatorFrame.midY,frame.midY,accuracy: 0.000001)
        XCTAssertEqual(bar.indicatorFrame.size.width,frame.size.width,accuracy: 0.000001)
        XCTAssertEqual(bar.indicatorFrame.size.height,frame.size.height,accuracy: 0.000001)
        XCTAssertEqual(requested,[3]); XCTAssertEqual(bar.selectedIndex,3)
        let release = SXXWGlassSpring(from: value,to: 1,velocity: velocity,response: 0.35,bounce: 0.15)
        now = 0.59; clock.sampleNow()
        let releasedSample = release.sample(fraction: CGFloat(0.04/release.lifetime))
        XCTAssertEqual(bar.indicatorAlignment,releasedSample.value,accuracy: 0.000001)
        XCTAssertEqual(bar.alignmentVelocity,releasedSample.velocity,accuracy: 0.000001)
        XCTAssertNotEqual(bar.indicatorFrame,frame)
        now = 0.55+release.lifetime+0.001; clock.sampleNow()
        XCTAssertEqual(bar.indicatorAlignment,1); XCTAssertEqual(bar.alignmentVelocity,0)
        XCTAssertFalse(clock.contains("glass.position")); XCTAssertEqual(requested,[3])
    }

    @MainActor func testHostRefusalReturnsDraggedIndicatorAfterCallbackTurn() async throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        let window = mount(bar); defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); now = 0.25
        XCTAssertTrue(requested.isEmpty)
        bar.moveInteraction(to: CGPoint(x: 300,y: 32)); now = 0.5; clock.sampleNow()
        XCTAssertTrue(requested.isEmpty)
        XCTAssertGreaterThan(bar.indicatorAlignment,0)
        bar.endInteraction(at: CGPoint(x: 300,y: 32)); XCTAssertEqual(requested,[3]); XCTAssertEqual(bar.selectedIndex,0)
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        now = 2; clock.sampleNow(); now = 3; clock.sampleNow()
        XCTAssertEqual(bar.indicatorAlignment,-1); XCTAssertEqual(bar.contentScales,[1,1,1,1])
        XCTAssertEqual(requested,[3]); XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testComplementaryContentMasksExcludeUnselectedGlyphsInsideMovingPill() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        let window = mount(bar); defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        let layers = bar.subviews.compactMap { $0.layer.mask as? CAShapeLayer }
        let inverse = try XCTUnwrap(layers.first { $0.fillRule == .evenOdd })
        let forward = try XCTUnwrap(layers.first { $0.fillRule == .nonZero })
        func assertComplements(file: StaticString = #filePath,line: UInt = #line) throws {
            let selected = try XCTUnwrap(forward.path,file: file,line: line), unselected = try XCTUnwrap(inverse.path,file: file,line: line)
            // These are the actual renderer paths, not reconstructed geometry.
            for x in stride(from: CGFloat(9),through: 339,by: 15) {
                for y in stride(from: CGFloat(9),through: 54,by: 15) {
                    let point = CGPoint(x: x,y: y)
                    XCTAssertNotEqual(selected.contains(point,using: .winding),unselected.contains(point,using: .evenOdd),file: file,line: line)
                }
            }
            XCTAssertNil(inverse.animationKeys()); XCTAssertNil(forward.animationKeys())
        }
        try assertComplements()
        XCTAssertTrue(try XCTUnwrap(forward.path).contains(CGPoint(x: 45,y: 32),using: .winding))
        XCTAssertFalse(try XCTUnwrap(inverse.path).contains(CGPoint(x: 45,y: 32),using: .evenOdd))
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); now = 0.12
        bar.moveInteraction(to: CGPoint(x: 190,y: 32))
        XCTAssertTrue(clock.contains("glass.position"))
        XCTAssertTrue(clock.contains("glass.sway"))
        now = 0.2
        let rendersBeforeSample = bar.animationRenderCount
        clock.sampleNow()
        XCTAssertEqual(bar.animationRenderCount - rendersBeforeSample, 1)
        try assertComplements()
        let unselectedView = try XCTUnwrap(bar.subviews.first { $0.layer.mask === inverse })
        for content in unselectedView.subviews { XCTAssertTrue(content.transform.isIdentity) }
        let selectedView = try XCTUnwrap(bar.subviews.first { $0.layer.mask === forward })
        XCTAssertTrue(selectedView.subviews.contains { $0.transform.a > 1 })
        let controls = accessibleControls(in: bar)
        XCTAssertEqual(controls.count,4); XCTAssertTrue(controls[0].accessibilityTraits.contains(.selected))
        bar.cancelInteraction(); try assertComplements()
        XCTAssertFalse(bar.isInteracting); XCTAssertEqual(bar.contentScales,[1,1,1,1])
    }

    @MainActor func testDragReleaseAcrossTabBoundaryUsesFinalTouchOnce() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: 104); bar.layoutIfNeeded()
        var now: CFTimeInterval = 0
        bar.elementMotion.timeSource = { now }
        var requested: [Int] = []
        bar.onSelected = { requested.append($0) }
        let boundary = bar.barFrame.width/2
        let lastMove = CGPoint(x: boundary-1,y: 32), release = CGPoint(x: boundary+1,y: 32)

        bar.beginInteraction(at: CGPoint(x: boundary-43,y: 32))
        now = 0.5; bar.moveInteraction(to: lastMove)
        XCTAssertTrue(requested.isEmpty)
        now = 0.55; bar.endInteraction(at: release)
        bar.endInteraction(at: release)
        XCTAssertEqual(requested,[2])
        XCTAssertFalse(bar.isInteracting)
        XCTAssertEqual(bar.selectedIndex,0)
    }

    @MainActor func testDragReleaseAfterPauseUsesFinalTouchWithoutEarlierFling() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: 104); bar.layoutIfNeeded()
        var now: CFTimeInterval = 0
        bar.elementMotion.timeSource = { now }
        var requested: [Int] = []
        bar.onSelected = { requested.append($0) }

        bar.beginInteraction(at: CGPoint(x: 160,y: 32))
        now = 0.05; bar.moveInteraction(to: CGPoint(x: 174,y: 32))
        XCTAssertTrue(requested.isEmpty)
        now = 0.55; bar.endInteraction(at: CGPoint(x: 176,y: 32))
        bar.endInteraction(at: CGPoint(x: 176,y: 32))
        XCTAssertEqual(requested,[2])
        XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testQuickDragReleaseKeepsFlingWithRepeatedOrCoalescedSample() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: 104); bar.layoutIfNeeded()
        bar.elementMotion.timeSource = { 0 }
        var requested: [Int] = []
        bar.onSelected = { requested.append($0) }

        bar.beginInteraction(at: CGPoint(x: 146,y: 32), timestamp: 1)
        bar.moveInteraction(to: CGPoint(x: 174,y: 32), timestamp: 1.02)
        bar.endInteraction(at: CGPoint(x: 174,y: 32), timestamp: 1.028)
        XCTAssertEqual(requested,[2])

        bar.semanticContentAttribute = .forceRightToLeft
        bar.setNeedsLayout(); bar.layoutIfNeeded()
        bar.beginInteraction(at: CGPoint(x: 146,y: 32), timestamp: 2)
        bar.moveInteraction(to: CGPoint(x: 174,y: 32), timestamp: 2.02)
        bar.endInteraction(at: CGPoint(x: 176,y: 32), timestamp: 2.02)
        bar.endInteraction(at: CGPoint(x: 176,y: 32), timestamp: 2.02)
        XCTAssertEqual(requested,[2,0])
        XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testDragReleaseUsesVelocityFromFinalTouchSample() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: 104); bar.layoutIfNeeded()
        var requested: [Int] = []
        bar.onSelected = { requested.append($0) }

        bar.beginInteraction(at: CGPoint(x: 132,y: 32), timestamp: 1)
        bar.moveInteraction(to: CGPoint(x: 170,y: 32), timestamp: 1.3)
        bar.endInteraction(at: CGPoint(x: 174,y: 32), timestamp: 1.31)
        XCTAssertEqual(requested,[2])
        XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testDragReleaseWithoutValidTouchKeepsLastDragTarget() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        bar.frame = CGRect(x: 0,y: 0,width: 390,height: 104); bar.layoutIfNeeded()
        var requested: [Int] = []
        bar.onSelected = { requested.append($0) }
        let invalidReleases: [CGPoint?] = [nil, CGPoint(x: CGFloat.nan,y: 32)]

        for release in invalidReleases {
            bar.beginInteraction(at: CGPoint(x: 132,y: 32), timestamp: 1)
            bar.moveInteraction(to: CGPoint(x: 174,y: 32), timestamp: 1.02)
            bar.endInteraction(at: release, timestamp: 1.03)
        }
        XCTAssertEqual(requested,[1,1])
        XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testDragCancellationCommitsNearestButHostCancellationIsSilent() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        let window = mount(bar); defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        var requested: [Int] = []; bar.onSelected = { [weak bar] in requested.append($0); bar?.selectedIndex = $0 }
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); now = 0.25
        bar.moveInteraction(to: CGPoint(x: 220,y: 32)); bar.cancelTrackingInteraction()
        XCTAssertEqual(requested,[2]); XCTAssertEqual(bar.selectedIndex,2); XCTAssertFalse(bar.isInteracting)
        bar.beginInteraction(at: CGPoint(x: 220,y: 32)); now = 0.5; bar.moveInteraction(to: CGPoint(x: -1000,y: 32))
        bar.cancelInteraction(); XCTAssertEqual(requested,[2]); XCTAssertEqual(bar.indicatorAlignment,1.0/3,accuracy: 0.000001)
        XCTAssertEqual(bar.pressIntensity,0); XCTAssertFalse(clock.contains("glass.position"))
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); bar.cancelTrackingInteraction()
        XCTAssertEqual(requested,[2]); XCTAssertFalse(bar.isInteracting)
    }

    @MainActor func testDynamicReduceMotionKeepsLiveDragAndBackgroundUnmountStopFeedback() throws {
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: SXXWUIKitTheme())
        let window = mount(bar); defer { bar.removeFromSuperview(); window.isHidden = true }
        let clock = bar.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); now = 0.1; bar.moveInteraction(to: CGPoint(x: 160,y: 32)); now = 0.2; clock.sampleNow()
        clock.reducedMotionOverride = true
        NotificationCenter.default.post(name: UIAccessibility.reduceMotionStatusDidChangeNotification,object: nil)
        XCTAssertTrue(bar.isInteracting); XCTAssertEqual(bar.pressIntensity,0); XCTAssertEqual(bar.contentScales,[1,1,1,1])
        bar.moveInteraction(to: CGPoint(x: 260,y: 32)); XCTAssertGreaterThan(bar.indicatorAlignment,0)
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification,object: nil)
        XCTAssertFalse(bar.isInteracting); XCTAssertEqual(bar.indicatorAlignment,-1); XCTAssertTrue(requested.isEmpty)
        XCTAssertFalse(clock.contains("glass.position")); XCTAssertFalse(clock.contains("glass.intensity")); XCTAssertFalse(clock.contains("glass.sway"))
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification,object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification,object: nil)
        clock.reducedMotionOverride = false
        bar.beginInteraction(at: CGPoint(x: 46,y: 32)); bar.removeFromSuperview()
        XCTAssertFalse(bar.isInteracting); XCTAssertEqual(bar.pressIntensity,0); XCTAssertTrue(requested.isEmpty)
        XCTAssertFalse(clock.contains("glass.intensity"))
    }

    @MainActor func testMaterialFallbackThemeAndChineseLabelsUseExistingFontResolver() throws {
        let theme = SXXWUIKitTheme(), bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,materialMode: .compatible,theme: SXXWUIKitTheme())
        bar.setTheme(theme)
        XCTAssertEqual(bar.resolvedMaterial,UIAccessibility.isReduceTransparencyEnabled ? .opaque : .compatibleBlur)
        bar.reduceTransparency = true; XCTAssertEqual(bar.resolvedMaterial,.opaque)
        let overrides = try SXXWThemeOverrides(scalars: ["typography.labelSmall.size": 19,"typography.labelSmall.weight": 700])
        try theme.controller.update(.init(light: overrides,dark: overrides))
        let labels = descendantLabels(in: bar), expected = theme.resolve(for: bar.traitCollection).font(.labelSmall)
        XCTAssertEqual(labels.count,8); XCTAssertEqual(Set(labels.compactMap(\.text)),Set(["首页","发现","消息","我的"]))
        for label in labels { XCTAssertEqual(label.font,expected) }
        let controls = accessibleControls(in: bar)
        XCTAssertEqual(controls.count,4)
        let unselectedView = try XCTUnwrap(bar.subviews.first { ($0.layer.mask as? CAShapeLayer)?.fillRule == .evenOdd })
        for label in descendantLabels(in: unselectedView) {
            XCTAssertEqual(label.textColor,theme.resolve(for: bar.traitCollection).color(.contentPrimary))
        }
        let identity = controls.map(ObjectIdentifier.init)
        try theme.controller.setMode(.dark)
        XCTAssertEqual(accessibleControls(in: bar).map(ObjectIdentifier.init),identity)
        XCTAssertEqual(bar.resolvedMaterial,.opaque)
    }

    #if compiler(>=6.2)
    @available(iOS 26, *)
    @MainActor func testAutomaticGlassUsesClearBackplateAndReactsToAccessibility() throws {
        try XCTSkipIf(UIAccessibility.isReduceTransparencyEnabled, "The system has disabled translucent materials")
        let theme = SXXWUIKitTheme(configuration: .init(mode: .dark))
        let bar = try SXXWLiquidGlassTabBar(tabs: makeTabs(), selectedIndex: 0, theme: theme)
        let window = mount(bar)
        defer { bar.removeFromSuperview(); window.isHidden = true }
        let effects = bar.subviews.compactMap { $0 as? UIVisualEffectView }
        XCTAssertEqual(effects.count, 2)
        let backplate = try XCTUnwrap(effects.first)
        let indicator = try XCTUnwrap(effects.last)
        let resolved = theme.resolve(for: bar.traitCollection)
        let surface = try resolved.semanticColor("container.primary")
        let selection = try resolved.semanticColor("content.primary").withAlphaComponent(0.06)

        bar.traitOverrides.accessibilityContrast = .normal
        bar.updateTraitsIfNeeded()
        let clearGlass = try XCTUnwrap(backplate.effect as? UIGlassEffect)
        XCTAssertEqual(bar.resolvedMaterial, .nativeGlass)
        XCTAssertEqual(clearGlass.tintColor, UIColor.black.withAlphaComponent(0.28))
        XCTAssertEqual(backplate.contentView.backgroundColor, .clear)
        XCTAssertNil(indicator.effect)
        XCTAssertEqual(indicator.contentView.backgroundColor, selection)

        bar.traitOverrides.accessibilityContrast = .high
        bar.updateTraitsIfNeeded()
        let regularGlass = try XCTUnwrap(backplate.effect as? UIGlassEffect)
        XCTAssertEqual(bar.resolvedMaterial, .nativeGlass)
        XCTAssertEqual(regularGlass.tintColor, surface.withAlphaComponent(0.06))
        XCTAssertNotNil(indicator.effect as? UIGlassEffect)

        bar.reduceTransparency = true
        XCTAssertEqual(bar.resolvedMaterial, .opaque)
        XCTAssertNil(backplate.effect)
        XCTAssertEqual(backplate.contentView.backgroundColor, surface)
        XCTAssertNil(indicator.effect)
    }
    #endif

    func testSpringPreservesInitialVelocityAndConvergesWithFiniteSamples() {
        for response in [0.15,0.25,0.3,0.35] {
            let spring = SXXWGlassSpring(from: -0.8,to: 0.6,velocity: -3,response: response,bounce: response == 0.25 ? 0 : 0.15)
            XCTAssertEqual(spring.sample(fraction: 0).value,-0.8,accuracy: 0.000001)
            XCTAssertEqual(spring.sample(fraction: 0).velocity,-3,accuracy: 0.000001)
            for step in 0...100 {
                let sample = spring.sample(fraction: CGFloat(step)/100)
                XCTAssertTrue(sample.value.isFinite); XCTAssertTrue(sample.velocity.isFinite)
            }
            XCTAssertEqual(spring.sample(fraction: 1).value,0.6); XCTAssertEqual(spring.sample(fraction: 1).velocity,0)
        }
    }

    #if canImport(SwiftUI)
    @MainActor func testSwiftUIBindingRefusalReselectAndLatestCoordinatorCallback() {
        let theme = SXXWUIKitTheme(); var value = 0, callbacks: [Int] = []
        let rejecting = Binding<Int>(get: { value },set: { _ in })
        let first = SXXWLiquidGlassTabBarView(tabs: makeTabs(),selectedIndex: rejecting,theme: theme,onSelected: { callbacks.append($0) })
        let coordinator = first.makeCoordinator()
        let native = try! SXXWLiquidGlassTabBar(tabs: makeTabs(),selectedIndex: 0,theme: theme); coordinator.nativeView = native
        coordinator.selected(2); XCTAssertEqual(value,0); XCTAssertEqual(callbacks,[2])
        XCTAssertEqual(native.selectedIndex,0)
        let accepting = Binding<Int>(get: { value },set: { value = $0 })
        coordinator.parent = SXXWLiquidGlassTabBarView(tabs: makeTabs(),selectedIndex: accepting,theme: theme,onSelected: { callbacks.append($0+10) })
        coordinator.selected(1); coordinator.selected(1)
        XCTAssertEqual(value,1); XCTAssertEqual(native.selectedIndex,1); XCTAssertEqual(callbacks,[2,11,11])
    }
    #endif

    @MainActor private func makeTabs(withAlternateIcons: Bool = false) -> [SXXWLiquidGlassTab] {
        let selectedIcon = withAlternateIcons ? UIImage(systemName: "circle.fill") : nil
        return ["首页", "发现", "消息", "我的"].map {
            SXXWLiquidGlassTab(icon: UIImage(), label: $0, selectedIcon: selectedIcon)
        }
    }
    @MainActor private func mount(_ bar: SXXWLiquidGlassTabBar) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0,y: 0,width: 390,height: 844)), controller = UIViewController()
        controller.view.addSubview(bar); bar.frame = CGRect(x: 0,y: 100,width: 390,height: bar.intrinsicContentSize.height)
        window.rootViewController = controller; window.makeKeyAndVisible(); controller.view.layoutIfNeeded(); bar.layoutIfNeeded()
        return window
    }
    @MainActor private func accessibleControls(in root: UIView) -> [UIControl] {
        root.subviews.flatMap { view -> [UIControl] in
            if let control = view as? UIControl, control.isAccessibilityElement { return [control] }
            return accessibleControls(in: view)
        }
    }
    @MainActor private func descendantLabels(in root: UIView) -> [UILabel] {
        root.subviews.flatMap { view -> [UILabel] in
            if let label = view as? UILabel { return [label] }
            return descendantLabels(in: view)
        }
    }
}
#endif
