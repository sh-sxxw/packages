#if canImport(UIKit) && canImport(SwiftUI)
import XCTest
import SwiftUI
@testable import SXXWElementsUIKit
import SXXWElementsSwiftUI

@MainActor
private final class BridgeModel: ObservableObject {
    @Published var text = "中文输入123"
    @Published var callbackLabel = "initial"
    @Published var presented = true
    @Published var mounted = true
    @Published var loading = false
    @Published var reducedMotion = false
    @Published var tabIndex = 0
    @Published var acceptsChanges = true
    var bindingWrites = 0
    var events: [String] = []
    var reasons: [SXXWDismissReason] = []
    weak var dialog: SXXWDialogController<String>?
    var configureModal: ((SXXWDialogController<String>) -> Void)?
}

private struct InputHarness: View {
    @ObservedObject var model: BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View {
        let callbackLabel = model.callbackLabel
        return VStack {
            SXXWButtonView("Run", theme: theme) { model.events.append(callbackLabel) }
            SXXWInputView(text: $model.text, label: "Input", theme: theme).frame(height: 80)
        }
    }
}

private struct SwitchHarness: View {
    @ObservedObject var model: BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View { SXXWSwitchView(value: $model.loading,accessibleName: "Wrapped Switch",theme: theme).environment(\.sxxwReducedMotion,model.reducedMotion) }
}

private struct GlassHarness: View {
    @ObservedObject var model: BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View {
        let callback = model.callbackLabel
        return SXXWLiquidGlassTabBarView(tabs: ["首页","发现","消息","我的"].map { SXXWLiquidGlassTab(icon: UIImage(systemName: "circle")!,label: $0) },
            selectedIndex: Binding(get: { model.tabIndex },set: { if model.acceptsChanges { model.tabIndex = $0 } }),
            materialMode: model.acceptsChanges ? .automatic : .opaque,theme: theme,onSelected: { model.events.append("\(callback):\($0)") })
            .environment(\.sxxwReducedMotion,model.reducedMotion).frame(height: 104)
    }
}

private struct ModalHarness: View {
    @ObservedObject var model: BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View {
        let callbackLabel = model.callbackLabel
        return VStack {
            if model.mounted {
                SXXWModalHost<String>(isPresented: Binding(get: { model.presented }, set: { model.bindingWrites += 1; model.presented = $0 }), theme: theme, make: { theme, completion in
                    let dialog = SXXWDialogController<String>(title: "Modal", content: UILabel(), theme: theme, onResult: completion)
                    model.configureModal?(dialog); model.dialog = dialog
                    return dialog
                }, onResult: { result in
                    model.events.append(callbackLabel)
                    if case .cancelled(let reason) = result { model.reasons.append(reason) }
                }).frame(width: 200, height: 100).environment(\.sxxwReducedMotion,model.reducedMotion)
            }
        }
    }
}

private struct SkeletonHarness: View {
    @ObservedObject var model: BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View {
        let label = model.callbackLabel
        return SXXWSkeletonContentView(isLoading: model.loading, theme: theme, makePlaceholder: { UIView() }, makeContent: { UILabel() }, updateContent: { $0.text = label })
    }
}

final class SwiftUIBridgeTests: XCTestCase {
    @MainActor func testGlassWrapperKeepsNativeIdentityBindingsAndMidflightEnvironment() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin"))
        let host = UIHostingController(rootView: GlassHarness(model: model,theme: theme)), window = mount(host)
        host.view.backgroundColor = theme.resolve(for: host.traitCollection).color(.backgroundPage)
        await requireEventually { self.find(SXXWLiquidGlassTabBar.self,in: host.view) != nil }
        let bar = try XCTUnwrap(find(SXXWLiquidGlassTabBar.self,in: host.view)), clock = bar.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        model.tabIndex = 2; await requireEventually { bar.selectedIndex == 2 }
        now = 0.04; clock.sampleNow()
        XCTAssertGreaterThan(bar.indicatorAlignment,-1); XCTAssertLessThan(bar.indicatorAlignment,1.0/3)
        XCTAssertTrue(model.events.isEmpty)
        capture(window,"swiftui-glass-moving-pill-midpoint",hierarchy: true)
        let position = bar.indicatorAlignment
        model.tabIndex = 0; await requireEventually { bar.selectedIndex == 0 }
        XCTAssertTrue(find(SXXWLiquidGlassTabBar.self,in: host.view) === bar)
        XCTAssertEqual(bar.indicatorAlignment,position,accuracy: 0.001)
        model.reducedMotion = true; await requireEventually { bar.prefersReducedMotion }
        XCTAssertEqual(bar.indicatorAlignment,-1); XCTAssertEqual(bar.pressIntensity,0)
        XCTAssertFalse(clock.contains("glass.position")); XCTAssertEqual(bar.contentScales,[1,1,1,1])
        model.acceptsChanges = false; model.callbackLabel = "latest"
        await requireEventually { bar.materialMode == .opaque }
        bar.activateTab(at: 2)
        await requireEventually { model.events == ["latest:2"] }
        XCTAssertEqual(model.tabIndex,0); XCTAssertEqual(bar.selectedIndex,0); XCTAssertEqual(bar.indicatorAlignment,-1)
        model.acceptsChanges = true
        await requireEventually { bar.materialMode == .automatic }
        bar.activateTab(at: 3)
        await requireEventually { model.tabIndex == 3 }
        XCTAssertEqual(model.events,["latest:2","latest:3"]); XCTAssertEqual(bar.selectedIndex,3)
        capture(window,"swiftui-glass-reduced-terminal",hierarchy: true)
        model.reducedMotion = false; await requireEventually { !bar.prefersReducedMotion }
        now = 10
        bar.beginInteraction(at: CGPoint(x: bar.bounds.width-60,y: 32))
        now = 10.15; clock.sampleNow()
        XCTAssertGreaterThan(bar.pressIntensity,0); XCTAssertGreaterThan(bar.contentScales[3],1)
        XCTAssertGreaterThan(bar.indicatorFrame.height,56)
        capture(window,"swiftui-glass-chinese-pressed-midpoint",hierarchy: true)
        bar.cancelInteraction(); XCTAssertEqual(bar.contentScales,[1,1,1,1])
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testGlassLongPressThenDragCommitsOnlyFinalRequest() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController(), window = mount(host)
        let bar = try SXXWLiquidGlassTabBar(tabs: ["Home","Discover","Inbox","Profile"].map { SXXWLiquidGlassTab(icon: UIImage(),label: $0) },selectedIndex: 2,theme: theme)
        host.view.addSubview(bar); bar.frame = CGRect(x: 0,y: 100,width: host.view.bounds.width,height: 104); bar.layoutIfNeeded()
        defer { bar.removeFromSuperview(); window.isHidden = true; window.rootViewController = nil }
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        bar.beginInteraction(at: CGPoint(x: 220,y: 32))
        try await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertTrue(requested.isEmpty,"Press previews immediately; requests must wait for tap/drag resolution: \(requested)")
        bar.moveInteraction(to: CGPoint(x: 310,y: 32)); bar.endInteraction(at: CGPoint(x: 310,y: 32))
        XCTAssertEqual(requested,[3],"One long-press drag must request only its final tab")
    }
    @MainActor func testWrappedSwitchKeepsObjectAndVisibleMotionAcrossBindingUpdates() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        let host = UIHostingController(rootView: SwitchHarness(model: model,theme: theme))
        let window = mount(host)
        await requireEventually { self.find(SXXWSwitch.self,in: host.view) != nil }
        let control = try XCTUnwrap(find(SXXWSwitch.self,in: host.view)), clock = control.elementMotion
        clock.finishAll(); clock.automaticallyTicks = false
        var now: CFTimeInterval = 0; clock.timeSource = { now }
        model.loading = true; await requireEventually { control.value }
        now = 0.099; clock.sampleNow()
        XCTAssertGreaterThan(control.thumbPosition,1); XCTAssertEqual(control.thumbWidth,21,accuracy: 0.01)
        capture(window,"swiftui-switch-spring-midpoint")
        let position = control.thumbPosition
        model.loading = false; await requireEventually { !control.value }
        XCTAssertTrue(find(SXXWSwitch.self,in: host.view) === control)
        XCTAssertEqual(control.thumbPosition,position,accuracy: 0.001)
        model.reducedMotion = true
        await requireEventually { control.prefersReducedMotion }
        XCTAssertEqual(control.thumbPosition,0); XCTAssertEqual(control.thumbWidth,18)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testModalVisibleExitFinishesBeforeOnceOnlyResultDelivery() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        var now: CFTimeInterval = 0
        model.configureModal = { dialog in dialog.transitionMotion.automaticallyTicks = false; dialog.transitionMotion.timeSource = { now } }
        let host = UIHostingController(rootView: ModalHarness(model: model,theme: theme)); let window = mount(host)
        await requireEventually { model.dialog?.transitionMotion.contains("modal") == true }
        let dialog = try XCTUnwrap(model.dialog), clock = dialog.transitionMotion
        now = 0.075; clock.sampleNow()
        XCTAssertGreaterThan(dialog.panel.alpha,0); XCTAssertLessThan(dialog.panel.alpha,1)
        capture(window,"dialog-entrance-midpoint")
        let visible = dialog.panel.alpha
        model.presented = false; await requireEventually { dialog.isFinishing }
        XCTAssertEqual(dialog.panel.alpha,visible,accuracy: 0.001); XCTAssertTrue(model.events.isEmpty)
        now = 0.15; clock.sampleNow()
        XCTAssertGreaterThan(dialog.panel.alpha,0); XCTAssertLessThan(dialog.panel.alpha,visible); XCTAssertTrue(model.events.isEmpty)
        capture(window,"dialog-exit-midpoint")
        now = 0.24; clock.sampleNow()
        await requireEventually { model.events.count == 1 }
        XCTAssertEqual(model.reasons,[.programmatic]); XCTAssertNil(dialog.presentingViewController)
        dialog.cancel(.backdrop); XCTAssertEqual(model.events.count,1)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testModalEnvironmentReductionFinishesExitAndDeliversOnce() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        var now: CFTimeInterval = 0
        model.configureModal = { dialog in dialog.transitionMotion.automaticallyTicks = false; dialog.transitionMotion.timeSource = { now } }
        let host = UIHostingController(rootView: ModalHarness(model: model,theme: theme)); let window = mount(host)
        await requireEventually { model.dialog?.transitionMotion.contains("modal") == true }
        let dialog = try XCTUnwrap(model.dialog)
        now = 0.075; dialog.transitionMotion.sampleNow()
        model.presented = false; await requireEventually { dialog.isFinishing }
        XCTAssertTrue(model.events.isEmpty)
        model.reducedMotion = true
        await requireEventually { model.events.count == 1 }
        XCTAssertTrue(dialog.prefersReducedMotion); XCTAssertEqual(model.reasons,[.programmatic]); XCTAssertNil(dialog.presentingViewController)
        dialog.cancel(.hostRemoved); XCTAssertEqual(model.events.count,1)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testMenuExitDeliversSelectedOptionOnceAfterRemoval() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController()
        let window = mount(host), anchor = SXXWButton("Menu",theme: theme)
        host.view.addSubview(anchor); anchor.frame = CGRect(x: 20,y: 100,width: 120,height: 44)
        var values: [Int] = []
        let menu = try SXXWMenu(options: [SXXWElementOption(1,title: "One"),SXXWElementOption(2,title: "Two")],theme: theme) { values.append($0) }
        let controller = try XCTUnwrap(menu.present(from: host,anchor: anchor))
        await requireEventually { controller.viewIfLoaded?.window != nil && controller.view.alpha == 1 && self.findButton("Two",in: controller.view)?.alpha == 1 }
        let button = try XCTUnwrap(findButton("Two",in: controller.view))
        let targetWindow = try XCTUnwrap(button.window), rect = button.convert(button.bounds,to: button.window)
        let hit = targetWindow.hitTest(CGPoint(x: rect.midX,y: rect.midY),with: nil)
        XCTAssertTrue(hit === button || hit?.isDescendant(of: button) == true,"Native row must receive its visible center; rect=\(rect), hit=\(String(describing: hit)), root=\(controller.view.frame), interaction=\(controller.view.isUserInteractionEnabled)")
        button.activate()
        XCTAssertTrue(values.isEmpty)
        await requireEventually { values == [2] }
        XCTAssertNil(controller.presentingViewController)
        button.activate(); XCTAssertEqual(values,[2])
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testRepeatedMenuTriggerPreservesActiveSelectionCallback() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController()
        let window = mount(host)
        let anchor = try SXXWMenuButton("Menu",options: [SXXWElementOption(1,title: "One"),SXXWElementOption(2,title: "Two")],theme: theme)
        host.view.addSubview(anchor); anchor.frame = CGRect(x: 20,y: 100,width: 120,height: 44)
        var values: [Int] = []; anchor.onSelect = { values.append($0) }
        anchor.activate(); await requireEventually { host.presentedViewController != nil }
        let controller = try XCTUnwrap(host.presentedViewController)
        await requireEventually { controller.viewIfLoaded?.window != nil && controller.view.alpha == 1 && self.findButton("Two",in: controller.view)?.alpha == 1 }
        anchor.activate(); XCTAssertTrue(host.presentedViewController === controller)
        let button = try XCTUnwrap(findButton("Two",in: controller.view)); button.activate()
        await requireEventually { values == [2] }
        XCTAssertNil(host.presentedViewController); XCTAssertEqual(values,[2])
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testMenuFlipsIntoSafeAreaSupportsRTLAndLongContentScrolling() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController(), window = mount(host)
        let anchor = SXXWButton("Menu",theme: theme); host.view.addSubview(anchor)
        anchor.frame = CGRect(x: host.view.bounds.width-100,y: host.view.bounds.height-80,width: 44,height: 44)
        var values: [Int] = []
        let menu = try SXXWMenu(options: (0..<30).map { SXXWElementOption($0,title: "Option \($0)") },theme: theme) { values.append($0) }
        let controller = try XCTUnwrap(menu.present(from: host,anchor: anchor)); controller.view.semanticContentAttribute = .forceRightToLeft; controller.view.setNeedsLayout(); controller.view.layoutIfNeeded()
        await requireEventually { controller.view.window != nil && self.findButton("Option 29",in: controller.view)?.alpha == 1 }
        let scroll = try XCTUnwrap(find(UIScrollView.self,in: controller.view))
        let viewport = scroll.convert(scroll.bounds,to: controller.view), source = anchor.convert(anchor.bounds,to: controller.view), safe = controller.view.safeAreaLayoutGuide.layoutFrame
        XCTAssertLessThanOrEqual(viewport.maxY,source.minY); XCTAssertGreaterThanOrEqual(viewport.minY,safe.minY)
        XCTAssertGreaterThanOrEqual(viewport.minX,safe.minX); XCTAssertLessThanOrEqual(viewport.maxX,safe.maxX)
        XCTAssertEqual(viewport.maxX,source.maxX,accuracy: 0.5); XCTAssertLessThanOrEqual(viewport.height,420)
        XCTAssertGreaterThan(scroll.contentSize.height,scroll.bounds.height)
        let last = try XCTUnwrap(findButton("Option 29",in: controller.view))
        scroll.scrollRectToVisible(last.convert(last.bounds,to: scroll),animated: false); scroll.layoutIfNeeded()
        let visibleLast = last.convert(last.bounds,to: controller.view)
        XCTAssertGreaterThanOrEqual(visibleLast.minY,viewport.minY-0.5); XCTAssertLessThanOrEqual(visibleLast.maxY,viewport.maxY+0.5)
        last.activate(); await requireEventually { values == [29] }; XCTAssertNil(host.presentedViewController)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testMenuEscapeAndHostRemovalNeverCommitSelection() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController(), window = mount(host)
        let anchor = SXXWButton("Menu",theme: theme); host.view.addSubview(anchor); anchor.frame = CGRect(x: 20,y: 100,width: 120,height: 44)
        var values: [Int] = []
        let menu = try SXXWMenu(options: [SXXWElementOption(1,title: "One")],theme: theme) { values.append($0) }
        var controller = try XCTUnwrap(menu.present(from: host,anchor: anchor))
        await requireEventually { controller.view.window != nil && self.findButton("One",in: controller.view)?.alpha == 1 }
        let escape = try XCTUnwrap(controller.keyCommands?.first(where: { $0.input == UIKeyCommand.inputEscape }))
        XCTAssertTrue(controller.canBecomeFirstResponder); controller.perform(escape.action)
        await requireEventually { host.presentedViewController == nil }; XCTAssertTrue(values.isEmpty)
        controller = try XCTUnwrap(menu.present(from: host,anchor: anchor))
        await requireEventually { controller.view.window != nil }
        host.dismiss(animated: false)
        await requireEventually { host.presentedViewController == nil }; XCTAssertTrue(values.isEmpty)
        XCTAssertNil(controller.view.window)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testMenuHostRemovalDuringSelectionExitDeliversOnceAfterRemoval() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController(), window = mount(host)
        let anchor = SXXWButton("Menu",theme: theme); host.view.addSubview(anchor); anchor.frame = CGRect(x: 20,y: 100,width: 120,height: 44)
        var values: [Int] = []
        let menu = try SXXWMenu(options: [SXXWElementOption(1,title: "One")],theme: theme) { values.append($0) }
        let controller = try XCTUnwrap(menu.present(from: host,anchor: anchor))
        await requireEventually { controller.view.window != nil && self.findButton("One",in: controller.view)?.alpha == 1 }
        let button = try XCTUnwrap(findButton("One",in: controller.view)); button.activate(); XCTAssertTrue(values.isEmpty)
        host.dismiss(animated: false)
        await requireEventually { values == [1] }; XCTAssertNil(host.presentedViewController)
        button.activate(); XCTAssertEqual(values,[1])
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor private func findButton(_ title: String,in root: UIView) -> SXXWButton? {
        if let button = root as? SXXWButton, button.title == title { return button }
        for child in root.subviews { if let button = findButton(title,in: child) { return button } }
        return nil
    }
    @MainActor private func capture(_ window: UIWindow,_ name: String,hierarchy: Bool = false) {
        let image = UIGraphicsImageRenderer(size: window.bounds.size).image { context in
            if hierarchy { XCTAssertTrue(window.drawHierarchy(in: window.bounds,afterScreenUpdates: true)) }
            else { window.layer.render(in: context.cgContext) }
        }
        let attachment = XCTAttachment(image: image); attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    @MainActor func testSkeletonRefreshPreservesHostFlagsAndContentIdentity() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        let host = UIHostingController(rootView: SkeletonHarness(model: model, theme: theme)); let window = mount(host)
        await requireEventually { self.find(SXXWSkeletonView.self, in: host.view) != nil }
        let skeleton = try XCTUnwrap(find(SXXWSkeletonView.self, in: host.view))
        let content = try XCTUnwrap(skeleton.content as? UILabel)
        content.isUserInteractionEnabled = false; content.accessibilityElementsHidden = true
        model.callbackLabel = "updated"; try theme.controller.setMode(.dark)
        await requireEventually { content.text == "updated" }
        XCTAssertTrue(find(SXXWSkeletonView.self, in: host.view) === skeleton)
        XCTAssertTrue(skeleton.content === content)
        XCTAssertFalse(content.isUserInteractionEnabled); XCTAssertTrue(content.accessibilityElementsHidden)
        model.loading = true
        await requireEventually { skeleton.isLoading }
        model.callbackLabel = "loading update"
        await requireEventually { content.text == "loading update" }
        model.loading = false
        await requireEventually { !skeleton.isLoading }
        XCTAssertTrue(content.superview === skeleton)
        XCTAssertFalse(content.isUserInteractionEnabled); XCTAssertTrue(content.accessibilityElementsHidden)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testStableInputIdentityAndLatestCallbackAcrossHostAndThemeUpdates() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        let host = UIHostingController(rootView: InputHarness(model: model, theme: theme))
        let window = mount(host)
        await requireEventually { self.find(SXXWInput.self, in: host.view) != nil }
        let input = try XCTUnwrap(find(SXXWInput.self, in: host.view))
        let button = try XCTUnwrap(find(SXXWButton.self, in: host.view))
        input.textField.becomeFirstResponder()
        let start = input.textField.position(from: input.textField.beginningOfDocument, offset: 1)!
        let end = input.textField.position(from: input.textField.beginningOfDocument, offset: 4)!
        input.textField.selectedTextRange = input.textField.textRange(from: start, to: end)
        let range = input.selectedOffsets
        model.callbackLabel = "updated"; try theme.controller.setMode(.dark)
        await requireEventually { button.titleLabel.text == "Run" }
        // Give SwiftUI its next update transaction before invoking the native object.
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(find(SXXWInput.self, in: host.view) === input)
        XCTAssertEqual(input.selectedOffsets, range); XCTAssertTrue(input.textField.isFirstResponder)
        XCTAssertTrue(find(SXXWButton.self, in: host.view) === button)
        XCTAssertNotNil(button.onPress)
        XCTAssertTrue(button.isEnabled); XCTAssertFalse(button.isLoading)
        button.activate(); XCTAssertEqual(model.events, ["updated"])
        model.text = "外部同步"
        await requireEventually { input.text == "外部同步" }
        XCTAssertEqual(model.events, ["updated"])
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testIntrinsicInputSizingDoesNotConsumeTallHostingProposal() {
        let theme = SXXWUIKitTheme()
        let view = SXXWInputView(text: .constant(""), label: "Input", hint: "Hint", theme: theme).frame(minHeight: 90)
        let host = UIHostingController(rootView: view)
        host.loadViewIfNeeded()
        let fitting = host.sizeThatFits(in: CGSize(width: 320, height: 10000))
        XCTAssertGreaterThanOrEqual(fitting.height, 90)
        XCTAssertLessThan(fitting.height, 200, "An intrinsic input must not stretch to a tall preview measurement proposal")
    }
    @MainActor func testInitiallyPresentedModalAndProgrammaticDismissProduceOneLatestResult() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        let host = UIHostingController(rootView: ModalHarness(model: model, theme: theme)); let window = mount(host)
        await requireEventually { model.dialog?.presentingViewController != nil }
        model.callbackLabel = "updated"
        try await Task.sleep(nanoseconds: 100_000_000)
        model.presented = false
        await requireEventually { model.events.count == 1 }
        XCTAssertEqual(model.events, ["updated"]); XCTAssertEqual(model.reasons, [.programmatic])
        model.dialog?.cancel(.backdrop)
        XCTAssertEqual(model.events.count, 1)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor func testDismantleDeliversHostRemovedOnceWithoutWritingOldBinding() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme()
        let host = UIHostingController(rootView: ModalHarness(model: model, theme: theme)); let window = mount(host)
        await requireEventually { model.dialog?.presentingViewController != nil }
        model.mounted = false
        await requireEventually { model.events.count == 1 }
        XCTAssertEqual(model.reasons, [.hostRemoved]); XCTAssertEqual(model.bindingWrites, 0)
        XCTAssertTrue(model.presented)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(model.events.count, 1)
        window.isHidden = true; window.rootViewController = nil
    }
    @MainActor private func mount(_ controller: UIViewController) -> UIWindow {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first!
        let window = UIWindow(windowScene: scene)
        window.rootViewController = controller; window.makeKeyAndVisible(); controller.view.layoutIfNeeded(); return window
    }
    @MainActor private func requireEventually(_ predicate: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let passed = await waitUntil(predicate)
        XCTAssertTrue(passed, file: file, line: line)
    }
    @MainActor private func waitUntil(_ predicate: () -> Bool) async -> Bool {
        for _ in 0..<80 {
            if predicate() { return true }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return predicate()
    }
    @MainActor private func find<Native: UIView>(_ type: Native.Type, in root: UIView) -> Native? {
        if let result = root as? Native { return result }
        for child in root.subviews { if let result = find(type, in: child) { return result } }
        return nil
    }
}
#endif
