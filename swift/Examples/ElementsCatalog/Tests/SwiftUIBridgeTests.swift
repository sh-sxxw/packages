#if canImport(UIKit) && canImport(SwiftUI)
import XCTest
import SwiftUI
@testable import SXXWElementsUIKit
import SXXWElementsSwiftUI
@testable import ElementsCatalog

@MainActor
private final class BridgeModel: ObservableObject {
    @Published var text = "中文输入123"
    @Published var callbackLabel = "initial"
    @Published var presented = true
    @Published var mounted = true
    @Published var loading = false
    @Published var reducedMotion = false
    @Published var tabIndex = 0
    @Published var glassSelectedIcon = UIImage(systemName: "circle.fill")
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
    private static let outlineIcon = UIImage(systemName: "circle")!
    @ObservedObject var model: BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View {
        let callback = model.callbackLabel
        let selectedIcon = model.glassSelectedIcon
        let tabs = ["首页", "发现", "消息", "我的"].map {
            SXXWLiquidGlassTab(icon: Self.outlineIcon, label: $0, selectedIcon: selectedIcon)
        }
        return SXXWLiquidGlassTabBarView(tabs: tabs,
            selectedIndex: Binding(get: { model.tabIndex },set: { if model.acceptsChanges { model.tabIndex = $0 } }),
            materialMode: model.acceptsChanges ? .automatic : .opaque,theme: theme,onSelected: { model.events.append("\(callback):\($0)") })
            .environment(\.sxxwReducedMotion,model.reducedMotion)
    }
}

@MainActor
private final class MainTabBridgeModel: ObservableObject {
    @Published var ids = ["home", "time", "settings"]
    @Published var selection = "home"
    @Published var acceptsSelection = true
    var requests: [String] = []
}

private struct MainTabHarness: View {
    @ObservedObject var model: MainTabBridgeModel
    let theme: SXXWUIKitTheme

    var body: some View {
        SXXWMainTabView(tabs: model.ids.map { SXXWMainTab(id: $0, title: $0.capitalized) },
                       selection: Binding(get: { model.selection }, set: { if model.acceptsSelection { model.selection = $0 } }),
                       onSelected: { model.requests.append($0) }) { id in
            MainTabStatePage(id: id, theme: theme)
        }
    }
}

private struct MainTabStatePage: View {
    let id: String
    let theme: SXXWUIKitTheme
    @State private var count = 0

    var body: some View {
        SXXWButtonView("\(id): \(count)", theme: theme) { count += 1 }
    }
}

private struct TabThemeProbe: View {
    @Environment(\.sxxwTheme) var inherited
    @EnvironmentObject var observed: SXXWUIKitTheme
    @State private var count = 0

    var body: some View {
        let mode = inherited === observed ? observed.controller.configuration.mode.rawValue : "mismatch"
        return SXXWButtonView("\(mode) \(count)") { count += 1 }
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

@MainActor private final class P1BridgeModel: ObservableObject {
    @Published var accepts = true
    @Published var enabled = true
    @Published var reduced = false
    @Published var mounted = true
    @Published var european = false
    @Published var mixed = SXXWCheckboxState.unchecked
    @Published var slider = 3.0
    @Published var times = 60...180
    @Published var text = "1234.50"
    var numberWrites: [String] = []
    @Published var first = "Left"
    @Published var second = "Right"
    @Published var callback = "initial"
    @Published var width: CGFloat = 380
    @Published var date: SXXWCivilDate? = try! .init(key: "2026-12-03")
    @Published var monthGrid = CatalogMonth()
    @Published var selectedTitleColor: UIColor? = .systemYellow
    @Published var direction = LayoutDirection.leftToRight
    @Published var range: SXXWDateRange? = try! .init(start: .init(key: "2026-12-03"),end: .init(key: "2026-12-05"))
    @Published var constraints = try! SXXWDateConstraints(disabledDates: [.init(key: "2026-12-10")])
    var events: [String] = [], writes = 0, results: [SXXWDismissReason] = []
    weak var popup: SXXWPopupController<String>?
    var resultBeforeRemoval = false
}
private struct P1DateDemoHarness: View {
    @ObservedObject var model: P1BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View { P1SwiftUISample(theme: theme,section: .datePicker).disabled(!model.enabled) }
}
private struct MonthGridHarness: View {
    @ObservedObject var model: P1BridgeModel
    let theme: SXXWUIKitTheme
    var body: some View {
        if model.mounted {
            let callback = model.callback
            SXXWMonthGridView(page: model.monthGrid.current, previous: model.monthGrid.previous,
                              next: model.monthGrid.next, tintColor: .systemIndigo,
                              selectedTitleColor: model.selectedTitleColor, theme: theme,
                              onSelect: { day in
                model.events.append("\(callback):day:\(day)")
                if model.accepts { model.monthGrid.select(day) }
            }, onPage: { offset in
                model.events.append("\(callback):page:\(offset)")
                if model.accepts { model.monthGrid.move(offset) }
            })
            .frame(width: model.width)
            .environment(\.layoutDirection, model.direction)
            .environment(\.sxxwReducedMotion, model.reduced)
            .disabled(!model.enabled)
        }
    }
}
private struct P1BridgeHarness: View {
    @ObservedObject var model: P1BridgeModel
    let theme: SXXWUIKitTheme
    let kind: String
    private var dateBinding: Binding<SXXWCivilDate?> { Binding(get: { model.date },set: { model.writes += 1; if model.accepts { model.date = $0 } }) }
    private var numberBinding: Binding<String> {
        Binding(get: { model.text },set: { model.numberWrites.append($0); model.text = $0 })
    }
    var body: some View { content.environment(\.sxxwReducedMotion,model.reduced) }
    @ViewBuilder private var content: some View {
        if kind == "controls" {
            VStack {
                SXXWMixedCheckboxView("三态",value: Binding(get: { model.mixed },set: { if model.accepts { model.mixed = $0 } }),theme: theme)
                SXXWSliderView(value: Binding(get: { model.slider },set: { if model.accepts { model.slider = $0 } }),configuration: try! .init(minimum: 0,maximum: 10,step: 3),accessibleName: "滑杆",theme: theme,onStart: { _ in model.events.append("start") },onEnd: { _ in model.events.append("end") })
            }
        } else if kind == "number" {
            VStack { SXXWNumberInputView(text: numberBinding,label: "数字",numberFormat: .init(groupSeparator: model.european ? "." : ",",decimalSeparator: model.european ? "," : "."),theme: theme); SXXWInputPairView(first: $model.first,second: $model.second,firstLabel: "一",secondLabel: "二",theme: theme).frame(width: model.width) }
        } else if kind == "date" {
            SXXWDateCalendarView(value: dateBinding,initialMonth: try! .init(key: "2026-12-01"),constraints: model.constraints,confirmTitle: "确认日期",cancelTitle: "取消草稿",weekdayLabels: ["一","二","三","四","五","六","日"],theme: theme).frame(width: 268)
        } else if kind == "range" {
            SXXWDateRangeCalendarView(value: Binding(get: { model.range },set: { model.writes += 1; if model.accepts { model.range = $0 } }),initialMonth: try! .init(key: "2026-12-01"),constraints: model.constraints,confirmTitle: "确认区间",cancelTitle: "取消草稿",theme: theme).frame(width: 268)
        } else if model.mounted {
            SXXWPopupButtonView<String,UIStackView>("打开弹层",theme: theme,makeContent: { let content = UIStackView(); content.axis = .vertical; let label = UILabel(); label.text = "中文说明"; content.addArrangedSubview(label); content.addArrangedSubview(SXXWInput(text: "保留输入",theme: theme)); return content },updateContent: { _,trigger in model.popup = trigger.activePopup },onResult: { result in
                model.resultBeforeRemoval = model.popup?.presentingViewController != nil || model.popup?.viewIfLoaded?.window != nil
                model.events.append(model.callback)
                if case .cancelled(let reason) = result { model.results.append(reason) }
            }).frame(width: 180,height: 44)
        }
    }
}

final class SwiftUIBridgeTests: XCTestCase {
    @MainActor func testTimeRangeSliderBindingScopeAndRemoval() async throws {
        let first = SXXWUIKitTheme(), second = SXXWUIKitTheme()
        let model = P1BridgeModel()
        model.accepts = false
        let binding = Binding(get: { model.times }, set: { if model.accepts { model.times = $0 } })
        func content(_ scope: SXXWUIKitTheme, mounted: Bool = true, enabled: Bool = true) -> some View {
            SXXWThemeScope(theme: scope) {
                if mounted {
                    SXXWTimeRangeSliderView(duration: 240, selection: binding, step: 1,
                                            startLabel: "Start", endLabel: "End", distribution: [1, 3, 2])
                        .frame(width: 260)
                        .disabled(!enabled)
                }
            }
        }
        let host = UIHostingController(rootView: content(first))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWTimeRangeSlider.self, in: host.view)?.bounds.width == 260 }
        let slider = try XCTUnwrap(find(SXXWTimeRangeSlider.self, in: host.view))
        XCTAssertTrue(slider.theme === first)
        XCTAssertEqual(slider.bounds.height, slider.intrinsicContentSize.height, accuracy: 1)
        let handles = try XCTUnwrap(slider.accessibilityElements as? [UIAccessibilityElement])
        handles[0].accessibilityIncrement()
        XCTAssertEqual(slider.selection, 60...180)
        model.accepts = true
        handles[1].accessibilityIncrement()
        XCTAssertEqual(slider.selection, 60...181)
        XCTAssertEqual(model.times, 60...181)
        model.times = 0...120
        host.rootView = content(second, enabled: false)
        await requireEventually { slider.selection == 0...120 && slider.theme === second && !slider.isEnabled }
        XCTAssertTrue(find(SXXWTimeRangeSlider.self, in: host.view) === slider)
        host.rootView = content(second, mounted: false)
        await requireEventually { slider.window == nil && slider.onValueChanged == nil }
    }
    @MainActor func testCatalogButtonsShareHostAndKeepExplicitPreviewIsolated() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let light = try SXXWThemeOverrides.empty.withColor(.brandDefault, SXXWColor(hex: "#713DB5"))
        let dark = try SXXWThemeOverrides.empty.withColor(.brandDefault, SXXWColor(hex: "#FFB34A"))
        for usesSwiftUI in [false, true] {
            let theme = SXXWUIKitTheme(configuration: .init(mode: .light, light: light, dark: dark))
            let window = UIWindow(windowScene: scene)
            // A different window theme makes a missing SwiftUI injection observable.
            window.sxxwTheme = usesSwiftUI ? SXXWUIKitTheme() : theme
            let page: UIViewController = usesSwiftUI
                ? ElementsSwiftUIHostController(theme: theme, section: .button)
                : ElementsSampleController(section: .button)
            page.loadViewIfNeeded()
            window.rootViewController = UINavigationController(rootViewController: page)
            window.makeKeyAndVisible()
            defer { window.isHidden = true; window.rootViewController = nil }
            await requireEventually { self.findButton("品牌按钮", in: page.view)?.theme === theme }
            let inherited = try XCTUnwrap(findButton("品牌按钮", in: page.view))
            let local = try XCTUnwrap(findButton("独立预览", in: page.view))
            let preview = local.theme
            XCTAssertFalse(preview === theme)
            await requireEventually { inherited.visualBackgroundColor == theme.resolve(for: inherited.traitCollection).color(.brandDefault) }
            let initial = inherited.visualBackgroundColor
            let initialPreview = local.visualBackgroundColor

            try XCTUnwrap(findButton("暗色", in: page.view)).activate()
            await requireEventually {
                theme.controller.configuration.mode == .dark &&
                    inherited.visualBackgroundColor == theme.resolve(for: inherited.traitCollection).color(.brandDefault)
            }
            XCTAssertTrue(findButton("品牌按钮", in: page.view) === inherited)
            XCTAssertNotEqual(inherited.visualBackgroundColor, initial)
            XCTAssertTrue(findButton("独立预览", in: page.view)?.theme === preview)
            XCTAssertEqual(preview.controller.configuration.mode, .light)
            XCTAssertEqual(local.visualBackgroundColor, initialPreview)
        }
    }

    @MainActor func testP1SelectionGlyphOverflowSurvivesRealWindowRenderingAndRTL() throws {
        let theme = SXXWUIKitTheme(),host = UIViewController(),window = mount(host)
        try theme.controller.setMode(.light); host.view.backgroundColor = .white
        defer { window.isHidden = true; window.rootViewController = nil }
        let mixed = SXXWMixedCheckbox(label: "Selection",theme: theme),radio = SXXWRadio(isSelected: true,label: "Radio",theme: theme)
        for (index,view) in [mixed,radio].enumerated() {
            host.view.addSubview(view); view.frame = CGRect(x: 40,y: 100+index*70,width: 260,height: 48)
        }
        let clock = mixed.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }
        mixed.value = .checked; now = 0.08; clock.sampleNow(); XCTAssertGreaterThan(mixed.boxScale,1)
        for direction: UISemanticContentAttribute in [.forceLeftToRight,.forceRightToLeft] {
            for view in [mixed,radio] { view.semanticContentAttribute = direction; view.setNeedsLayout(); view.layoutIfNeeded() }
            let format = UIGraphicsImageRendererFormat(); format.scale = 3
            let image = UIGraphicsImageRenderer(size: host.view.bounds.size,format: format).image { _ in XCTAssertTrue(host.view.drawHierarchy(in: host.view.bounds,afterScreenUpdates: true)) }
            let source = try XCTUnwrap(image.cgImage)
            for view in [mixed,radio] {
                let x = direction == .forceLeftToRight ? view.frame.minX-4 : view.frame.maxX
                let crop = try XCTUnwrap(source.cropping(to: CGRect(x: x*3,y: (view.frame.midY-14)*3,width: 4*3,height: 28*3)))
                var pixels = [UInt8](repeating: 255,count: crop.width*crop.height*4)
                let painted = pixels.withUnsafeMutableBytes { raw -> Int in
                    let context = CGContext(data: raw.baseAddress,width: crop.width,height: crop.height,bitsPerComponent: 8,bytesPerRow: crop.width*4,space: CGColorSpaceCreateDeviceRGB(),bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                    context.draw(crop,in: CGRect(x: 0,y: 0,width: crop.width,height: crop.height))
                    return stride(from: 0,to: raw.count,by: 4).filter { 765-Int(raw[$0])-Int(raw[$0+1])-Int(raw[$0+2]) > 40 }.count
                }
                XCTAssertGreaterThan(painted,0,"The outer border and animated glyph must survive outside the control's logical start")
                let fit = view.systemLayoutSizeFitting(CGSize(width: 300,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel)
                XCTAssertGreaterThanOrEqual(fit.height,48)
            }
        }
    }

    @MainActor func testP1SliderEndpointInkSurvivesPressedScaleOutsideItsLogicalBounds() throws {
        let theme = SXXWUIKitTheme(),host = UIViewController(),window = mount(host)
        try theme.controller.setMode(.dark); host.view.backgroundColor = .white
        defer { window.isHidden = true; window.rootViewController = nil }
        for (index,value) in [0.0,10.0].enumerated() {
            let slider = try SXXWSlider(value: value,configuration: .init(minimum: 0,maximum: 10),accessibleName: "Endpoint",theme: theme)
            host.view.addSubview(slider); slider.frame = CGRect(x: 40,y: 100+index*70,width: 300,height: 44); slider.layoutIfNeeded()
            let clock = slider.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }
            XCTAssertTrue(slider.beginUserInteraction(at: CGPoint(x: value == 0 ? 5 : 295,y: 20))); now = 0.12; clock.sampleNow()
            XCTAssertGreaterThan(slider.thumbScale,1); XCTAssertEqual(slider.effectiveValue,value)
            let format = UIGraphicsImageRendererFormat(); format.scale = 3
            let image = UIGraphicsImageRenderer(size: host.view.bounds.size,format: format).image { _ in XCTAssertTrue(host.view.drawHierarchy(in: host.view.bounds,afterScreenUpdates: true)) }
            let source = try XCTUnwrap(image.cgImage),x = value == 0 ? slider.frame.minX-8 : slider.frame.maxX
            let crop = try XCTUnwrap(source.cropping(to: CGRect(x: x*3,y: (slider.frame.minY+5)*3,width: 8*3,height: 30*3)))
            var pixels = [UInt8](repeating: 255,count: crop.width*crop.height*4)
            let painted = pixels.withUnsafeMutableBytes { raw -> Int in
                let context = CGContext(data: raw.baseAddress,width: crop.width,height: crop.height,bitsPerComponent: 8,bytesPerRow: crop.width*4,space: CGColorSpaceCreateDeviceRGB(),bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                context.draw(crop,in: CGRect(x: 0,y: 0,width: crop.width,height: crop.height))
                return stride(from: 0,to: raw.count,by: 4).filter { 765-Int(raw[$0])-Int(raw[$0+1])-Int(raw[$0+2]) > 40 }.count
            }
            XCTAssertGreaterThan(painted,0,"Endpoint halo and thumb must remain visible beyond the logical touch-coordinate bounds")
            slider.endUserInteraction(at: .zero,cancelled: true); slider.removeFromSuperview()
        }
    }

    @MainActor func testGlassWrapperKeepsNativeIdentityBindingsAndMidflightEnvironment() async throws {
        let model = BridgeModel(), theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin"))
        let host = UIHostingController(rootView: GlassHarness(model: model,theme: theme)), window = mount(host)
        host.view.backgroundColor = theme.resolve(for: host.traitCollection).color(.backgroundPage)
        await requireEventually { self.find(SXXWLiquidGlassTabBar.self,in: host.view) != nil }
        let bar = try XCTUnwrap(find(SXXWLiquidGlassTabBar.self,in: host.view)), clock = bar.elementMotion
        await requireEventually { bar.bounds.height == bar.intrinsicContentSize.height }
        XCTAssertEqual(bar.bounds.height, SXXWLiquidGlassTabBar.extent, accuracy: 0.001)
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
        XCTAssertEqual(bar.selectedIconFractions, [1, 0, 0, 0])
        let replacementIcon = try XCTUnwrap(UIImage(systemName: "square.fill"))
        model.glassSelectedIcon = replacementIcon
        await requireEventually { bar.tabs.first?.selectedIcon == replacementIcon }
        XCTAssertTrue(find(SXXWLiquidGlassTabBar.self, in: host.view) === bar)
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

    @MainActor func testGlassWrapperPublishesLatestSelectionAfterFirstRenderedFrame() async throws {
        let model = BridgeModel()
        let host = UIHostingController(rootView: GlassHarness(model: model, theme: SXXWUIKitTheme()))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { (self.find(SXXWLiquidGlassTabBar.self, in: host.view)?.barFrame.width ?? 0) > 8 }
        let bar = try XCTUnwrap(find(SXXWLiquidGlassTabBar.self, in: host.view))
        let clock = bar.elementMotion
        clock.finishAll()
        clock.automaticallyTicks = false
        clock.reducedMotionOverride = false
        var now: CFTimeInterval = 0
        clock.timeSource = { now }

        bar.activateTab(at: 1)
        XCTAssertEqual(bar.pendingPresentationIndex, 1)
        bar.activateTab(at: 0)
        XCTAssertNil(bar.pendingPresentationIndex)
        XCTAssertTrue(model.events.isEmpty)

        bar.activateTab(at: 2)
        bar.activateTab(at: 3)
        XCTAssertEqual(bar.pendingPresentationIndex, 3)
        XCTAssertEqual(model.tabIndex, 0)
        XCTAssertEqual(bar.selectedIndex, 0)
        XCTAssertTrue(model.events.isEmpty)

        model.callbackLabel = "latest"
        model.acceptsChanges = false
        await requireEventually { bar.materialMode == .opaque }
        XCTAssertEqual(bar.pendingPresentationIndex, 3)
        model.acceptsChanges = true
        await requireEventually { bar.materialMode == .automatic }

        let initialCapsuleCenter = bar.indicatorFrame.midX
        let rendersBeforeFrame = bar.animationRenderCount
        now = 0.05
        clock.sampleNow()
        XCTAssertEqual(bar.animationRenderCount - rendersBeforeFrame, 1)
        XCTAssertGreaterThan(abs(bar.indicatorFrame.midX - initialCapsuleCenter), 1)
        await withCheckedContinuation { continuation in DispatchQueue.main.async { continuation.resume() } }
        XCTAssertEqual(bar.pendingPresentationIndex, 3)
        XCTAssertEqual(model.tabIndex, 0)
        XCTAssertEqual(bar.selectedIndex, 0)
        XCTAssertTrue(model.events.isEmpty)

        now = 0.07
        clock.sampleNow()
        await requireEventually { model.tabIndex == 3 }
        XCTAssertEqual(model.events, ["latest:3"])
        XCTAssertEqual(bar.selectedIndex, 3)

        bar.activateTab(at: 1)
        XCTAssertEqual(bar.pendingPresentationIndex, 1)
        model.tabIndex = 2
        await requireEventually { bar.selectedIndex == 2 }
        XCTAssertNil(bar.pendingPresentationIndex)
        now = 0.1
        clock.sampleNow()
        XCTAssertEqual(model.tabIndex, 2)
        XCTAssertEqual(model.events, ["latest:3"])

        bar.activateTab(at: 1)
        XCTAssertEqual(bar.pendingPresentationIndex, 1)
        clock.reducedMotionOverride = nil
        model.reducedMotion = true
        await requireEventually { model.tabIndex == 1 }
        XCTAssertNil(bar.pendingPresentationIndex)
        XCTAssertEqual(model.events, ["latest:3", "latest:1"])
    }

    #if os(iOS)
    @MainActor private func findTable(in parent: UIViewController) -> SXXWTableViewController? {
        if let table = parent as? SXXWTableViewController { return table }
        return parent.children.lazy.compactMap { self.findTable(in: $0) }.first
    }

    @MainActor func testGroupedChoiceUsesLatestBindingAndOnlyCommitsHostSelection() async throws {
        let root = SXXWUIKitTheme(), local = SXXWUIKitTheme()
        let groups = [
            SXXWChoiceGroup(id: "options", items: [.init(id: "daily", title: "Daily")]),
            SXXWChoiceGroup(id: "filtered", header: "Hidden", items: []),
            SXXWChoiceGroup(id: "extra", items: [.init(id: "weekly", title: "Weekly")],
                            disclosureTitle: "More options")
        ]
        var expanded: Set<String> = ["other"]
        var writes = 0
        let binding = Binding(get: { expanded }, set: { expanded = $0; writes += 1 })
        var selections: [String] = []
        func content(_ selection: String, groupsBinding: Binding<Set<String>>, theme: SXXWUIKitTheme? = nil,
                     disabled: Bool = false, mounted: Bool = true,
                     select: @escaping (String) -> Void) -> some View {
            SXXWThemeScope(theme: root) {
                if mounted {
                    SXXWGroupedChoiceView(groups: groups, selection: selection,
                                          expandedGroupIDs: groupsBinding, theme: theme, onSelect: select)
                        .disabled(disabled)
                }
            }
        }
        let host = UIHostingController(rootView: content("daily", groupsBinding: .constant([])) { _ in
            XCTFail("An outdated callback received the selection")
        })
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        let first = IndexPath(row: 0, section: 0)
        let more = IndexPath(row: 0, section: 2)
        let weekly = IndexPath(row: 1, section: 2)
        await requireEventually { self.findTable(in: host)?.tableView.cellForRow(at: more) != nil }
        let controller = try XCTUnwrap(findTable(in: host))
        let table = try XCTUnwrap(controller.tableView)
        XCTAssertEqual(table.rect(forSection: 1).height, 0, accuracy: 0.5)
        XCTAssertTrue(controller.theme === root)
        XCTAssertEqual(table.cellForRow(at: first)?.accessoryType, .checkmark)
        let record: (String) -> Void = { selections.append($0) }
        host.rootView = content("daily", groupsBinding: binding, theme: local, select: record)
        await requireEventually { controller.theme === local }
        table.delegate?.tableView?(table, didSelectRowAt: more)
        XCTAssertEqual(expanded, ["other", "extra"])
        XCTAssertEqual(writes, 1)
        XCTAssertTrue(selections.isEmpty)

        host.rootView = content("daily", groupsBinding: binding, select: record)
        await requireEventually { controller.theme === root && table.cellForRow(at: weekly) != nil }
        XCTAssertEqual(table.rect(forSection: 1).height, 0, accuracy: 0.5)
        table.delegate?.tableView?(table, didSelectRowAt: weekly)
        XCTAssertEqual(selections, ["weekly"])
        XCTAssertEqual(table.cellForRow(at: first)?.accessoryType, .checkmark)
        host.rootView = content("weekly", groupsBinding: binding, disabled: true, select: record)
        await requireEventually {
            !table.isUserInteractionEnabled && table.cellForRow(at: weekly)?.accessoryType == .checkmark
        }
        table.delegate?.tableView?(table, didSelectRowAt: more)
        table.delegate?.tableView?(table, didSelectRowAt: first)
        XCTAssertEqual(writes, 1)
        XCTAssertEqual(selections, ["weekly"])
        host.rootView = content("weekly", groupsBinding: binding, select: record)
        await requireEventually { table.isUserInteractionEnabled }
        table.delegate?.tableView?(table, didSelectRowAt: more)
        XCTAssertEqual(expanded, ["other"])
        XCTAssertEqual(writes, 2)
        XCTAssertTrue(findTable(in: host) === controller)
        host.rootView = content("weekly", groupsBinding: binding, mounted: false, select: record)
        await requireEventually { self.findTable(in: host) == nil && controller.onAction == nil }
    }

    @MainActor func testTableUpdatesInPlaceAndRestoresTheLatestThemeScope() async throws {
        let first = SXXWUIKitTheme(), second = SXXWUIKitTheme(), local = SXXWUIKitTheme()
        let detail = SXXWTableRow(id: "detail", title: "Details", accessory: .disclosure)
        let initial = [SXXWTableSection(id: "settings", rows: [detail])]
        func sections(isOn: Bool) -> [SXXWTableSection] {
            [SXXWTableSection(id: "settings", rows: [
                SXXWTableRow(id: "alerts", title: "Alerts", accessory: .toggle(isOn)), detail
            ])]
        }
        func content(_ scope: SXXWUIKitTheme, _ data: [SXXWTableSection], explicit: SXXWUIKitTheme? = nil,
                     disabled: Bool = false, mounted: Bool = true, direction: LayoutDirection = .leftToRight,
                     onAction: @escaping (SXXWTableAction) -> Void) -> some View {
            SXXWThemeScope(theme: scope) {
                if mounted {
                    SXXWTableView(sections: data, emptyText: "Empty", theme: explicit, onAction: onAction)
                        .disabled(disabled)
                        .environment(\.layoutDirection, direction)
                }
            }
        }
        var original: [SXXWTableAction] = [], latest: [SXXWTableAction] = []
        let record: (SXXWTableAction) -> Void = { latest.append($0) }
        let host = UIHostingController(rootView: content(first, initial) { original.append($0) })
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        let top = IndexPath(row: 0, section: 0)
        await requireEventually {
            self.findTable(in: host)?.tableView.cellForRow(at: top)?.accessibilityIdentifier == "detail"
        }
        let controller = try XCTUnwrap(findTable(in: host))
        let table = try XCTUnwrap(controller.tableView)
        XCTAssertTrue(controller.theme === first)
        table.delegate?.tableView?(table, didSelectRowAt: top)
        XCTAssertEqual(original, [.select(id: "detail")])

        let off = sections(isOn: false)
        host.rootView = content(first, off, explicit: local, onAction: record)
        await requireEventually {
            controller.theme === local && controller.sections == off &&
                table.cellForRow(at: top)?.accessibilityIdentifier == "alerts"
        }
        host.rootView = content(second, off, explicit: local, disabled: true, direction: .rightToLeft, onAction: record)
        await requireEventually { !table.isUserInteractionEnabled && table.semanticContentAttribute == .forceRightToLeft }
        let disabledToggle = try XCTUnwrap(table.cellForRow(at: top)?.accessoryView as? UISwitch)
        XCTAssertFalse(disabledToggle.isEnabled)
        table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: 1, section: 0))
        XCTAssertTrue(controller.theme === local)
        host.rootView = content(second, off, onAction: record)
        await requireEventually { controller.theme === second && table.isUserInteractionEnabled }
        XCTAssertTrue(latest.isEmpty)

        let toggle = try XCTUnwrap(table.cellForRow(at: top)?.accessoryView as? UISwitch)
        XCTAssertTrue(toggle.isEnabled)
        XCTAssertEqual(table.semanticContentAttribute, .forceLeftToRight)
        toggle.setOn(true, animated: false)
        toggle.sendActions(for: .valueChanged)
        XCTAssertEqual(latest, [.toggle(id: "alerts", isOn: true)])
        let on = sections(isOn: true)
        host.rootView = content(second, on, onAction: record)
        await requireEventually {
            controller.sections == on && (table.cellForRow(at: top)?.accessoryView as? UISwitch)?.isOn == true
        }
        table.delegate?.tableView?(table, didSelectRowAt: IndexPath(row: 1, section: 0))
        XCTAssertEqual(original, [.select(id: "detail")])
        XCTAssertEqual(latest, [.toggle(id: "alerts", isOn: true), .select(id: "detail")])
        XCTAssertTrue(findTable(in: host) === controller)
        XCTAssertTrue(controller.tableView === table)

        host.rootView = content(second, on, mounted: false, onAction: record)
        await requireEventually { self.findTable(in: host) == nil && controller.onAction == nil }
    }
    #endif

    @MainActor func testMainTabsRetainSwiftUIPageStateWhenSelectionAndVisibilityChange() async throws {
        let model = MainTabBridgeModel()
        let host = UIHostingController(rootView: MainTabHarness(model: model, theme: SXXWUIKitTheme()))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }

        func findTabs(in parent: UIViewController) -> SXXWMainTabBarController<String>? {
            if let tabs = parent as? SXXWMainTabBarController<String> { return tabs }
            return parent.children.lazy.compactMap { findTabs(in: $0) }.first
        }

        await requireEventually { findTabs(in: host)?.selectedID == "home" }
        let tabs = try XCTUnwrap(findTabs(in: host))
        let home = try XCTUnwrap(tabs.selectedViewController)
        await requireEventually { self.findButton("home: 0", in: home.view) != nil }
        try XCTUnwrap(findButton("home: 0", in: home.view)).activate()
        await requireEventually { self.findButton("home: 1", in: home.view) != nil }

        model.selection = "time"
        await requireEventually { tabs.selectedID == "time" }
        model.ids = ["settings", "home"]
        await requireEventually { tabs.selectedID == "settings" }
        XCTAssertEqual(model.selection, "time")
        XCTAssertTrue(tabs.viewControllers?.last === home)
        model.ids = ["settings", "time", "home"]
        await requireEventually { tabs.selectedID == "time" }
        XCTAssertTrue(model.requests.isEmpty)

        model.acceptsSelection = false
        model.selection = "home"
        await requireEventually { tabs.selectedID == "home" }
        XCTAssertTrue(tabs.selectedViewController === home)
        await requireEventually { self.findButton("home: 1", in: home.view) != nil }

        let settings = try XCTUnwrap(tabs.viewControllers?.first)
        XCTAssertEqual(tabs.delegate?.tabBarController?(tabs, shouldSelect: settings), false)
        XCTAssertEqual(model.requests, ["settings"])
        XCTAssertEqual(model.selection, "home")
        XCTAssertEqual(tabs.selectedID, "home")
    }

    @MainActor func testGlassLongPressThenDragCommitsOnlyFinalRequest() async throws {
        let theme = SXXWUIKitTheme(), host = UIViewController(), window = mount(host)
        let bar = try SXXWLiquidGlassTabBar(tabs: ["Home","Discover","Inbox","Profile"].map { SXXWLiquidGlassTab(icon: UIImage(),label: $0) },selectedIndex: 2,theme: theme)
        host.view.addSubview(bar); bar.frame = CGRect(x: 0,y: 100,width: host.view.bounds.width,height: bar.intrinsicContentSize.height); bar.layoutIfNeeded()
        defer { bar.removeFromSuperview(); window.isHidden = true; window.rootViewController = nil }
        var requested: [Int] = []; bar.onSelected = { requested.append($0) }
        let trackWidth = bar.bounds.width - 2 * SXXWLiquidGlassTabBar.horizontalPadding
        let centerY = SXXWLiquidGlassTabBar.barHeight / 2
        let start = CGPoint(x: trackWidth * 0.625, y: centerY)
        let destination = CGPoint(x: trackWidth * 0.875, y: centerY)
        bar.beginInteraction(at: start)
        try await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertTrue(requested.isEmpty,"A long press waits for tap or drag completion: \(requested)")
        bar.moveInteraction(to: destination)
        bar.endInteraction(at: destination)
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

    @MainActor func testP1ControlledSwiftUISelectionSliderAndVisibleReducedMotion() async throws {
        let model = P1BridgeModel(),theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin"))
        let host = UIHostingController(rootView: P1BridgeHarness(model: model,theme: theme,kind: "controls")),window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWMixedCheckbox.self,in: host.view) != nil }
        let check = try XCTUnwrap(find(SXXWMixedCheckbox.self,in: host.view)),slider = try XCTUnwrap(find(SXXWSlider.self,in: host.view))
        let clock = check.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }
        check.activate(); await requireEventually { check.value == .checked }; now = 0.12; clock.sampleNow()
        XCTAssertGreaterThan(check.markProgress,0); XCTAssertLessThan(check.markProgress,1); capture(window,"p1-swiftui-checkbox-120ms",hierarchy: true)
        model.reduced = true; await requireEventually { check.prefersReducedMotion }; XCTAssertEqual(check.markProgress,1)
        check.activate(); await requireEventually { model.mixed == .mixed }; model.accepts = false
        try await Task.sleep(nanoseconds: 100_000_000); check.activate(); XCTAssertEqual(check.value,.mixed)
        slider.accessibilityIncrement(); XCTAssertEqual(model.slider,3); XCTAssertEqual(slider.effectiveValue,3); XCTAssertEqual(model.events,["start","end"])
        model.accepts = true; await requireEventually { model.accepts }; try await Task.sleep(nanoseconds: 100_000_000)
        slider.accessibilityIncrement(); await requireEventually { model.slider == 6 }; XCTAssertEqual(slider.effectiveValue,6)
        try theme.controller.setMode(.dark); model.mixed = .unchecked; await requireEventually { check.value == .unchecked }
        XCTAssertTrue(find(SXXWMixedCheckbox.self,in: host.view) === check); XCTAssertTrue(find(SXXWSlider.self,in: host.view) === slider)
        capture(window,"p1-swiftui-controlled-dark-reduced",hierarchy: true)
    }
    @MainActor func testP1SwiftUINumberLocaleAndPairReflowKeepActualEditors() async throws {
        let model = P1BridgeModel(),theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin"))
        let host = UIHostingController(rootView: P1BridgeHarness(model: model,theme: theme,kind: "number")),window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWNumberInput.self,in: host.view) != nil }
        let number = try XCTUnwrap(find(SXXWNumberInput.self,in: host.view)),pair = try XCTUnwrap(find(SXXWInputPair.self,in: host.view)),editor = number.input.textField,firstEditor = pair.firstInput.textField,secondEditor = pair.secondInput.textField
        editor.becomeFirstResponder(); let a = editor.position(from: editor.beginningOfDocument,offset: 2)!,b = editor.position(from: editor.beginningOfDocument,offset: 5)!; editor.selectedTextRange = editor.textRange(from: a,to: b)
        model.european = true; try theme.controller.setMode(.dark)
        await requireEventually { number.input.text == "1.234,50" }
        XCTAssertEqual(model.text,"1234.50"); XCTAssertEqual(number.input.selectedOffsets,NSRange(location: 2,length: 3)); XCTAssertTrue(editor.isFirstResponder); XCTAssertTrue(number.input.textField === editor)

        let separatorStart = try XCTUnwrap(editor.position(from: editor.beginningOfDocument,offset: 1))
        let separatorEnd = try XCTUnwrap(editor.position(from: editor.beginningOfDocument,offset: 2))
        editor.selectedTextRange = try XCTUnwrap(editor.textRange(from: separatorStart,to: separatorEnd))
        model.european = false
        model.text = "2234.50"
        await requireEventually { number.input.text == "2,234.50" }
        XCTAssertEqual(number.input.selectedOffsets,NSRange(location: 1,length: 1))
        XCTAssertTrue(editor.isFirstResponder)
        XCTAssertTrue(find(SXXWNumberInput.self,in: host.view) === number)
        XCTAssertTrue(model.numberWrites.isEmpty)
        editor.resignFirstResponder(); firstEditor.becomeFirstResponder(); let start = firstEditor.position(from: firstEditor.beginningOfDocument,offset: 1)!,end = firstEditor.position(from: firstEditor.beginningOfDocument,offset: 3)!; firstEditor.selectedTextRange = firstEditor.textRange(from: start,to: end)
        await requireEventually { pair.secondInput.frame.minY == 0 }; model.width = 300
        await requireEventually { pair.secondInput.frame.minY > pair.firstInput.frame.minY }
        XCTAssertEqual(pair.firstInput.frame.width,240); XCTAssertEqual(pair.secondInput.frame.width,96); XCTAssertTrue(pair.firstInput.textField === firstEditor); XCTAssertTrue(pair.secondInput.textField === secondEditor); XCTAssertTrue(firstEditor.isFirstResponder); XCTAssertEqual(pair.firstInput.selectedOffsets,NSRange(location: 1,length: 2))
        capture(window,"p1-swiftui-number-caret-pair-wrap",hierarchy: true)
    }
    @MainActor func testP1SwiftUIManualLeavesHaveVisibleDrawingAndSeparateCaption() async throws {
        let theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin"))
        for section: CatalogSection in [.slider,.valueProgress,.countBadge] {
            try theme.controller.setMode(.light)
            let host = UIHostingController(rootView: P1SwiftUISample(theme: theme,section: section)),window = mount(host)
            defer { window.isHidden = true; window.rootViewController = nil }
            await requireEventually {
                if let slider = self.find(SXXWSlider.self,in: host.view) { return slider.bounds.width > 0 && slider.bounds.height > 0 }
                if let progress = self.find(SXXWValueProgress.self,in: host.view) { return progress.bounds.width > 0 && progress.bounds.height > 0 }
                if let badge = self.find(SXXWCountBadge.self,in: host.view) { return badge.bounds.width > 0 && badge.bounds.height > 0 }
                return false
            }
            func all<Native: UIView>(_ type: Native.Type,_ root: UIView) -> [Native] { (root as? Native).map { [$0] } ?? root.subviews.flatMap { all(type,$0) } }
            let views: [UIView],captionNeedle: String
            switch section {
            case .slider:
                let slider = try XCTUnwrap(find(SXXWSlider.self,in: host.view)); views = [slider]; captionNeedle = "0/3/6/9/10 网格"
                XCTAssertGreaterThanOrEqual(slider.bounds.height,44); XCTAssertGreaterThan(slider.bounds.width,200)
                XCTAssertEqual(slider.subviews.compactMap { $0 as? UILabel }.count,5)
                for label in slider.subviews.compactMap({ $0 as? UILabel }) { XCTAssertLessThanOrEqual(label.frame.maxY,slider.bounds.height+0.1) }
            case .valueProgress:
                let progress = all(SXXWValueProgress.self,host.view); XCTAssertEqual(progress.count,2); views = progress; captionNeedle = "确定值160ms"
                for p in progress { XCTAssertGreaterThanOrEqual(p.bounds.height,p.shape == .linear ? 4 : 24); XCTAssertGreaterThanOrEqual(p.bounds.width,24) }
            default:
                let badges = all(SXXWCountBadge.self,host.view); XCTAssertEqual(badges.count,2); views = badges; captionNeedle = "计数与dot独立"
                for badge in badges { XCTAssertFalse(badge.isHidden); XCTAssertGreaterThanOrEqual(badge.bounds.height,badge.mode == .dot ? 8 : 18); XCTAssertGreaterThanOrEqual(badge.bounds.width,badge.mode == .dot ? 8 : 18) }
            }
            let caption = try XCTUnwrap(all(UILabel.self,host.view).first { $0.text?.hasPrefix(captionNeedle) == true })
            for appearance: SXXWThemeMode in [.light,.dark] {
                try theme.controller.setMode(appearance); try await Task.sleep(nanoseconds: 100_000_000); host.view.layoutIfNeeded()
                for view in views {
                    XCTAssertGreaterThanOrEqual(caption.convert(caption.bounds,to: host.view).minY,view.convert(view.bounds,to: host.view).maxY)
                    assertP1VisibleInk(view,region: view is SXXWSlider ? CGRect(x: 0,y: 10,width: view.bounds.width,height: 20) : nil)
                }
                capture(window,"p1-swiftui-leaf-\(section.rawValue)-\(appearance)",hierarchy: true)
            }
        }
    }
    @MainActor private func assertP1VisibleInk(_ view: UIView,region: CGRect? = nil,file: StaticString = #filePath,line: UInt = #line) {
        guard view.bounds.width > 0 && view.bounds.height > 0 else { XCTFail("Manual leaf has an empty drawing surface",file: file,line: line); return }
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = false
        let image = UIGraphicsImageRenderer(size: view.bounds.size,format: format).image { _ in XCTAssertTrue(view.drawHierarchy(in: view.bounds,afterScreenUpdates: true),file: file,line: line) }
        guard let source = image.cgImage,let cg = region.map({ source.cropping(to: $0) }) ?? source else { XCTFail("Missing drawing pixels",file: file,line: line); return }
        let width = cg.width,height = cg.height; var bytes = [UInt8](repeating: 0,count: width*height*4)
        let result: (Int,Int) = bytes.withUnsafeMutableBytes { raw in
            guard let context = CGContext(data: raw.baseAddress,width: width,height: height,bitsPerComponent: 8,bytesPerRow: width*4,space: CGColorSpaceCreateDeviceRGB(),bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return (0,0) }
            context.draw(cg,in: CGRect(x: 0,y: 0,width: width,height: height))
            var painted = 0,minima = [255,255,255,255],maxima = [0,0,0,0]
            for offset in stride(from: 0,to: raw.count,by: 4) {
                if raw[offset+3] > 0 { painted += 1 }
                for channel in 0..<4 { minima[channel] = min(minima[channel],Int(raw[offset+channel])); maxima[channel] = max(maxima[channel],Int(raw[offset+channel])) }
            }
            return (painted,zip(minima,maxima).map { $0.1-$0.0 }.max() ?? 0)
        }
        XCTAssertGreaterThan(result.0,4,"Expected painted pixels in the native surface",file: file,line: line)
        XCTAssertGreaterThan(result.1,16,"Expected actual drawing, not an empty uniform surface",file: file,line: line)
    }
    @MainActor func testP1ProgressVisibleMidpointAndReducedIndeterminateState() async throws {
        let theme = SXXWUIKitTheme(),host = UIViewController(),window = mount(host)
        let progress = try SXXWValueProgress(value: 0,accessibleName: "示例进度",theme: theme)
        host.view.addSubview(progress); progress.frame = CGRect(x: 20,y: 140,width: 280,height: 4)
        defer { progress.removeFromSuperview(); window.isHidden = true; window.rootViewController = nil }
        let clock = progress.elementMotion; clock.finishAll(); clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }
        try progress.setValue(1); now = 0.08; clock.sampleNow()
        XCTAssertGreaterThan(progress.presentedValue,0); XCTAssertLessThan(progress.presentedValue,1); XCTAssertTrue(clock.contains("progressValue")); capture(window,"p1-progress-80ms",hierarchy: true)
        progress.prefersReducedMotion = true; XCTAssertEqual(progress.presentedValue,1); XCTAssertFalse(clock.contains("progressValue"))
        try progress.setValue(nil); XCTAssertFalse(clock.contains("progressIndeterminate")); XCTAssertEqual(progress.phase,0); XCTAssertNil(progress.accessibilityValue); XCTAssertFalse(progress.isHidden); capture(window,"p1-progress-static-reduced",hierarchy: true)
    }
    @MainActor func testP1CircularIndeterminateDrawsDistinctFramesThenStaticReducedInactiveAndResumed() async throws {
        let theme = SXXWUIKitTheme(),host = UIViewController(),window = mount(host)
        let circle = try SXXWValueProgress(value: nil,shape: .circular,accessibleName: "圆形不定进度",theme: theme)
        host.view.addSubview(circle); circle.frame = CGRect(x: 40,y: 140,width: 24,height: 24)
        defer { circle.removeFromSuperview(); window.isHidden = true; window.rootViewController = nil }
        let clock = circle.elementMotion; clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }; clock.cancel("progressIndeterminate")
        circle.isActive = true
        var frames: [Data] = []
        for time in [0.15,0.4,0.7] {
            now = time; clock.sampleNow(); XCTAssertGreaterThan(circle.phase,0); XCTAssertLessThan(circle.phase,1)
            assertP1VisibleInk(circle)
            let image = UIGraphicsImageRenderer(size: circle.bounds.size).image { _ in XCTAssertTrue(circle.drawHierarchy(in: circle.bounds,afterScreenUpdates: true)) }
            frames.append(try XCTUnwrap(image.pngData())); capture(window,"p1-circle-indeterminate-\(Int(time*1000))ms",hierarchy: true)
        }
        XCTAssertEqual(Set(frames).count,3,"The rendered circular arc must actually rotate")
        circle.prefersReducedMotion = true; XCTAssertFalse(clock.contains("progressIndeterminate")); XCTAssertEqual(circle.phase,0); assertP1VisibleInk(circle); capture(window,"p1-circle-indeterminate-reduced",hierarchy: true)
        circle.prefersReducedMotion = false; circle.isActive = false; XCTAssertFalse(clock.contains("progressIndeterminate")); assertP1VisibleInk(circle); capture(window,"p1-circle-indeterminate-inactive",hierarchy: true)
        circle.isActive = true; XCTAssertTrue(clock.contains("progressIndeterminate")); now = 0.9; clock.sampleNow(); XCTAssertGreaterThan(circle.phase,0); assertP1VisibleInk(circle); capture(window,"p1-circle-indeterminate-resumed",hierarchy: true)
    }
    @MainActor func testP1MixedSliderAndProgressRenderThreeMidframesReverseAndReduce() throws {
        let theme = SXXWUIKitTheme(),host = UIViewController(),window = mount(host)
        let mixed = SXXWMixedCheckbox(label: "Animated selection",theme: theme),slider = try SXXWSlider(value: 0,configuration: .init(minimum: 0,maximum: 10),accessibleName: "Animated slider",theme: theme),progress = try SXXWValueProgress(value: 0.25,accessibleName: "Animated progress",theme: theme)
        host.view.addSubview(mixed); host.view.addSubview(slider); host.view.addSubview(progress)
        mixed.frame = CGRect(x: 40,y: 130,width: 300,height: 48); slider.frame = CGRect(x: 40,y: 220,width: 300,height: 44); progress.frame = CGRect(x: 40,y: 310,width: 300,height: 4)
        defer { window.isHidden = true; window.rootViewController = nil }
        func verify(_ view: UIView,_ clock: SXXWElementMotion,name: String,times: [Double],start: () throws -> Void,read: () -> CGFloat,reverse: () throws -> Void,reduce: () -> Void,terminal: CGFloat) throws {
            clock.finishAll(); clock.automaticallyTicks = false; var now: CFTimeInterval = 0; clock.timeSource = { now }; try start()
            var frames: [Data] = []
            for time in times {
                now = time; clock.sampleNow(); assertP1VisibleInk(view)
                let image = UIGraphicsImageRenderer(size: view.bounds.size).image { _ in XCTAssertTrue(view.drawHierarchy(in: view.bounds,afterScreenUpdates: true)) }
                frames.append(try XCTUnwrap(image.pngData())); capture(window,"p1-motion-render-\(name)-\(Int(time*1000))ms",hierarchy: true)
            }
            XCTAssertEqual(Set(frames).count,3,"Three sampled motion states must render differently")
            let current = read(); try reverse(); XCTAssertEqual(read(),current,accuracy: 0.001,"Reversal starts from the current presentation")
            now += 0.03; clock.sampleNow(); XCTAssertLessThan(read(),current); XCTAssertGreaterThan(read(),terminal)
            capture(window,"p1-motion-render-\(name)-reversed",hierarchy: true); reduce(); XCTAssertEqual(read(),terminal,accuracy: 0.001); assertP1VisibleInk(view); capture(window,"p1-motion-render-\(name)-reduced",hierarchy: true)
        }
        try verify(mixed,mixed.elementMotion,name: "mixed",times: [0.09,0.13,0.18],start: { mixed.value = .checked },read: { mixed.markProgress },reverse: { mixed.value = .unchecked },reduce: { mixed.prefersReducedMotion = true },terminal: 0)
        try verify(slider,slider.elementMotion,name: "slider",times: [0.03,0.06,0.09],start: { try slider.setValue(10) },read: { slider.presentedFraction },reverse: { try slider.setValue(0) },reduce: { slider.prefersReducedMotion = true },terminal: 0)
        try verify(progress,progress.elementMotion,name: "progress",times: [0.03,0.06,0.09],start: { try progress.setValue(0.8) },read: { progress.presentedValue },reverse: { try progress.setValue(0.2) },reduce: { progress.prefersReducedMotion = true },terminal: 0.2)
    }
    @MainActor func testP1RangePanelRendersThreeEntranceFramesAndReducedMidExitOnce() async throws {
        let theme = SXXWUIKitTheme(),host = UIViewController(),window = mount(host),anchor = SXXWButton("Range",theme: SXXWUIKitTheme())
        host.view.addSubview(anchor); anchor.frame = CGRect(x: 80,y: 170,width: 180,height: 44)
        defer { window.isHidden = true; window.rootViewController = nil }
        var results = 0,now: CFTimeInterval = 0
        let panel = SXXWDateRangePickerController(range: try .init(start: .init(key: "2026-12-03"),end: .init(key: "2026-12-05")),initialMonth: try .init(key: "2026-12-01"),confirmTitle: "Confirm",cancelTitle: "Cancel",theme: theme) { _ in results += 1 }
        let clock = panel.transitionMotion; clock.automaticallyTicks = false; clock.timeSource = { now }
        XCTAssertTrue(panel.present(from: host,anchor: anchor)); await requireEventually { clock.contains("popup") }
        var previous: CGFloat = 0
        for time in [0.04,0.08,0.12] { now = time; clock.sampleNow(); XCTAssertGreaterThan(panel.body.alpha,previous); XCTAssertLessThan(panel.body.alpha,1); previous = panel.body.alpha; assertP1VisibleInk(panel.body); capture(window,"p1-range-panel-\(Int(time*1000))ms",hierarchy: true) }
        panel.cancel(); now = 0.15; clock.sampleNow(); XCTAssertGreaterThan(panel.body.alpha,0); XCTAssertLessThan(panel.body.alpha,previous); XCTAssertEqual(results,0); capture(window,"p1-range-panel-mid-exit",hierarchy: true)
        panel.prefersReducedMotion = true; await requireEventually { results == 1 }; XCTAssertNil(panel.presentingViewController); panel.cancel(); XCTAssertEqual(results,1)
    }
    @MainActor func testP1CatalogProgramActionStaysEnabledAndPendingReverseIsCancelledOnRemoval() async throws {
        func all<Native: UIView>(_ type: Native.Type,_ root: UIView) -> [Native] { (root as? Native).map { [$0] } ?? root.subviews.flatMap { all(type,$0) } }
        for swiftUI in [false,true] {
            let theme = SXXWUIKitTheme(),host: UIViewController
            if swiftUI { host = UIHostingController(rootView: P1SwiftUISample(theme: theme,section: .slider)) }
            else { host = P1CatalogController(theme: theme,section: .slider,usesSwiftUI: false) }
            let window = mount(host)
            defer { window.isHidden = true; window.rootViewController = nil }
            await requireEventually { self.find(SXXWSlider.self,in: host.view) != nil }
            let slider = try XCTUnwrap(find(SXXWSlider.self,in: host.view))
            let enabled = try XCTUnwrap(all(SXXWCheckbox.self,host.view).first { $0.accessibilityLabel == "启用控件" })
            enabled.activate(); await requireEventually { !slider.isEnabled }
            let program = try XCTUnwrap(all(SXXWButton.self,host.view).first { $0.title == "程序更新滑杆" })
            XCTAssertTrue(program.isEnabled); program.activate(); await requireEventually { slider.value == 10 }
            XCTAssertTrue(find(SXXWSlider.self,in: host.view) === slider)
            let reverse = try XCTUnwrap(all(SXXWButton.self,host.view).first { $0.title == "快速反向" })
            reverse.activate()
            // The second update is due after 60ms. Poll within a display frame,
            // rather than letting the usual 50ms polling alias the brief first value.
            for _ in 0..<50 where slider.value != 0 { try await Task.sleep(nanoseconds: 1_000_000) }
            XCTAssertEqual(slider.value,0)
            host.view.removeFromSuperview(); window.isHidden = true; window.rootViewController = nil
            try await Task.sleep(nanoseconds: 120_000_000)
            XCTAssertEqual(slider.value,0,"Removing the page must cancel its deferred second update")
        }
    }
    @MainActor func testP1MotionActionsReflowForNarrowWidthAndLargeTypeKeepingFullLabels() async throws {
        func all<Native: UIView>(_ type: Native.Type,_ root: UIView) -> [Native] { (root as? Native).map { [$0] } ?? root.subviews.flatMap { all(type,$0) } }
        let root = UIViewController(),catalog = P1CatalogController(theme: SXXWUIKitTheme(),section: .mixedCheckbox,usesSwiftUI: false)
        root.addChild(catalog); root.view.addSubview(catalog.view); catalog.didMove(toParent: root)
        let window = mount(root); defer { window.isHidden = true; window.rootViewController = nil }
        catalog.view.frame = CGRect(x: 0,y: 0,width: 390,height: 760); catalog.view.layoutIfNeeded()
        let names = ["播放对应动画","快速反向","中途减弱动画"]
        let buttons = try names.map { name in try XCTUnwrap(all(SXXWButton.self,catalog.view).first { $0.title == name }) }
        func y(_ button: SXXWButton) -> CGFloat { button.convert(button.bounds,to: catalog.view).minY }
        await requireEventually { abs(y(buttons[0])-y(buttons[2])) < 1 }
        catalog.view.frame.size.width = 240; catalog.view.setNeedsLayout(); catalog.view.layoutIfNeeded()
        await requireEventually { y(buttons[0]) < y(buttons[1]) && y(buttons[1]) < y(buttons[2]) }
        catalog.view.frame.size.width = 390
        root.setOverrideTraitCollection(UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge),forChild: catalog)
        catalog.view.setNeedsLayout(); catalog.view.layoutIfNeeded()
        await requireEventually { y(buttons[0]) < y(buttons[1]) && y(buttons[1]) < y(buttons[2]) }
        for button in buttons {
            XCTAssertEqual(button.titleLabel.text,button.title); XCTAssertGreaterThanOrEqual(button.bounds.height,44)
            let full = button.titleLabel.sizeThatFits(CGSize(width: button.titleLabel.bounds.width,height: .greatestFiniteMagnitude))
            XCTAssertGreaterThanOrEqual(button.titleLabel.bounds.height+0.5,full.height,"Motion action labels must remain fully laid out")
        }
        capture(window,"p1-motion-actions-large-type-reflow",hierarchy: true)
    }
    @MainActor func testP1SwiftUIDateDemoKeepsControlledValueAndCancelsOnceOnDismantle() async throws {
        func all<Native: UIView>(_ type: Native.Type,_ root: UIView) -> [Native] { (root as? Native).map { [$0] } ?? root.subviews.flatMap { all(type,$0) } }
        let theme = SXXWUIKitTheme(),model = P1BridgeModel(),host = UIHostingController(rootView: AnyView(P1DateDemoHarness(model: model,theme: theme))),window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWDatePicker.self,in: host.view) != nil }
        var picker: SXXWDatePicker? = try XCTUnwrap(find(SXXWDatePicker.self,in: host.view))
        host.view.layoutIfNeeded(); picker?.button.layoutIfNeeded()
        let calendarImage = try XCTUnwrap(all(UIImageView.self,try XCTUnwrap(picker).button).first { !$0.isHidden && $0.image != nil })
        XCTAssertGreaterThanOrEqual(calendarImage.bounds.width,14); XCTAssertGreaterThanOrEqual(calendarImage.bounds.height,14)
        model.enabled = false; await requireEventually { picker?.isEnabled == false }; model.enabled = true; await requireEventually { picker?.isEnabled == true }; XCTAssertTrue(find(SXXWDatePicker.self,in: host.view) === picker)
        let accepts = try XCTUnwrap(all(SXXWCheckbox.self,host.view).first { $0.accessibilityLabel == "允许宿主更新" })
        accepts.activate(); await requireEventually { !accepts.value }
        picker?.prefersReducedMotion = true; XCTAssertTrue(picker?.show() == true)
        await requireEventually { picker?.activeController?.viewIfLoaded?.window != nil }
        picker?.activeController?.calendar.select(try .init(key: "2026-12-06")); picker?.activeController?.calendar.confirmSelection()
        await requireEventually { picker?.activeController == nil }
        XCTAssertEqual(picker?.value?.key,"2026-12-03")
        try theme.controller.setMode(.dark); await requireEventually { picker?.button.accessibilityValue == "2026-12-03" }
        XCTAssertTrue(find(SXXWDatePicker.self,in: host.view) === picker)
        picker?.prefersReducedMotion = true; XCTAssertTrue(picker?.show() == true)
        await requireEventually { picker?.activeController?.viewIfLoaded?.window != nil }
        var reasons: [SXXWDismissReason] = []
        let callback = picker?.onResult
        picker?.onResult = { result in if case .cancelled(let reason) = result { reasons.append(reason) }; callback?(result) }
        weak var released = picker
        host.rootView = AnyView(EmptyView())
        await requireEventually { reasons == [.hostRemoved] }
        picker = nil; await requireEventually { released == nil }
        try await Task.sleep(nanoseconds: 100_000_000); XCTAssertEqual(reasons,[.hostRemoved])
    }
    @MainActor func testP1NumberExampleActionKeepsCompactTrailingLayoutAndVisibleIcon() async throws {
        func images(_ view: UIView) -> [UIImageView] { (view as? UIImageView).map { [$0] } ?? view.subviews.flatMap(images) }
        for wrapper in [true,false] {
            let theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin")),host: UIViewController
            if wrapper { host = UIHostingController(rootView: P1SwiftUISample(theme: theme,section: .numberInput)) }
            else { host = P1CatalogController(theme: theme,section: .numberInput,usesSwiftUI: false) }
            let window = mount(host); defer { window.isHidden = true; window.rootViewController = nil }
            await requireEventually { self.find(SXXWNumberInput.self,in: host.view) != nil }
            let number = try XCTUnwrap(find(SXXWNumberInput.self,in: host.view)),button = number.actionButton
            host.view.layoutIfNeeded(); number.layoutIfNeeded(); button.layoutIfNeeded()
            let glyph = try XCTUnwrap(images(button).first { !$0.isHidden && $0.image != nil })
            print("P1_NUMBER_ACTION wrapper=\(wrapper) field=\(number.input.textField.frame) trailing=\(number.input.trailingView.frame) button=\(button.frame) natural=\(button.intrinsicContentSize) glyph=\(glyph.frame) image=\(String(describing: glyph.image?.size)) inset=\(String(describing: glyph.image?.alignmentRectInsets))")
            XCTAssertLessThanOrEqual(button.bounds.width,45,"The icon action must keep its 44pt hit width instead of taking the editor's remaining space")
            XCTAssertGreaterThanOrEqual(glyph.bounds.width,16); XCTAssertGreaterThanOrEqual(glyph.bounds.height,16)
            XCTAssertGreaterThan(number.input.textField.bounds.width,number.input.inputContainer.bounds.width*0.6)
            let format = UIGraphicsImageRendererFormat(); format.scale = 3
            let image = UIGraphicsImageRenderer(size: glyph.bounds.size,format: format).image { _ in XCTAssertTrue(glyph.drawHierarchy(in: glyph.bounds,afterScreenUpdates: true)) }
            let attachment = XCTAttachment(image: image); attachment.name = wrapper ? "p1-number-glyph-swiftui" : "p1-number-glyph-uikit"; attachment.lifetime = .keepAlways; add(attachment)
            let cg = try XCTUnwrap(image.cgImage); var bytes = [UInt8](repeating: 0,count: cg.width*cg.height*4)
            let width = bytes.withUnsafeMutableBytes { raw -> Int in
                let context = CGContext(data: raw.baseAddress,width: cg.width,height: cg.height,bitsPerComponent: 8,bytesPerRow: cg.width*4,space: CGColorSpaceCreateDeviceRGB(),bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; context.draw(cg,in: CGRect(x: 0,y: 0,width: cg.width,height: cg.height))
                var left = cg.width,right = -1
                for y in 0..<cg.height { for x in 0..<cg.width where raw[(y*cg.width+x)*4+3] > 64 { left = min(left,x); right = max(right,x) } }
                return max(0,right-left+1)
            }
            XCTAssertGreaterThanOrEqual(width,36,"The 16pt image view must draw a readable horizontal ellipsis")
            capture(window,wrapper ? "p1-number-action-swiftui" : "p1-number-action-uikit",hierarchy: true)
        }
    }
    @MainActor func testP1UIKitPairPreviewContainsBothWrappedEditors() async throws {
        let theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin")),catalog = P1CatalogController(theme: SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin")),section: .inputPair,usesSwiftUI: false)
        let root = UITabBarController(); root.viewControllers = [UINavigationController(rootViewController: catalog)]; let window = mount(root)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWInputPair.self,in: root.view) != nil }
        let pair = try XCTUnwrap(find(SXXWInputPair.self,in: root.view)); root.view.layoutIfNeeded()
        XCTAssertGreaterThan(pair.secondInput.frame.minY,0); XCTAssertGreaterThanOrEqual(pair.bounds.height,pair.secondInput.frame.maxY)
        XCTAssertGreaterThanOrEqual(pair.firstInput.inputContainer.bounds.height,44); XCTAssertGreaterThanOrEqual(pair.secondInput.inputContainer.bounds.height,44)
        func labels(_ view: UIView) -> [UILabel] { (view as? UILabel).map { [$0] } ?? view.subviews.flatMap(labels) }
        let caption = try XCTUnwrap(labels(root.view).first { $0.text == "240 + 8 + 96，不足宽度整块换行，两个编辑对象独立" })
        XCTAssertGreaterThanOrEqual(caption.convert(caption.bounds,to: root.view).minY,pair.secondInput.convert(pair.secondInput.bounds,to: root.view).maxY)
        let fitting = SXXWInputPair(firstLabel: "First",secondLabel: "Second",theme: theme)
        fitting.frame = CGRect(x: 0,y: 0,width: 400,height: 66); fitting.layoutIfNeeded()
        let narrow = fitting.systemLayoutSizeFitting(CGSize(width: 300,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel)
        XCTAssertEqual(narrow.height,fitting.firstInput.frame.height+8+fitting.secondInput.frame.height,accuracy: 0.1)
        let firstEditor = fitting.firstInput.textField,secondEditor = fitting.secondInput.textField
        _ = fitting.firstInput.setText("Left"); let a = firstEditor.position(from: firstEditor.beginningOfDocument,offset: 1)!,b = firstEditor.position(from: firstEditor.beginningOfDocument,offset: 3)!; firstEditor.selectedTextRange = firstEditor.textRange(from: a,to: b)
        for width: CGFloat in [400,300,400] {
            let size = fitting.systemLayoutSizeFitting(CGSize(width: width,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel)
            fitting.frame.size = size; fitting.setNeedsLayout(); fitting.layoutIfNeeded()
            XCTAssertEqual(fitting.bounds.width,width); XCTAssertLessThanOrEqual(fitting.secondInput.frame.maxY,fitting.bounds.height+0.1)
            XCTAssertEqual(fitting.secondInput.frame.minY == 0,width >= 344)
            XCTAssertTrue(fitting.firstInput.textField === firstEditor); XCTAssertTrue(fitting.secondInput.textField === secondEditor)
            XCTAssertEqual(fitting.firstInput.selectedOffsets,NSRange(location: 1,length: 2))
        }
        capture(window,"p1-uikit-pair-complete-wrapped-height",hierarchy: true)
    }
    @MainActor func testP1NumberGroupingBackspaceMovesCaretAndThenDeletesDigitInBothHosts() async throws {
        let theme = SXXWUIKitTheme()
        for usesSwiftUI in [false, true] {
            let model = P1BridgeModel()
            model.european = usesSwiftUI
            let host: UIViewController
            if usesSwiftUI {
                host = UIHostingController(rootView: P1BridgeHarness(model: model,theme: theme,kind: "number"))
            } else {
                host = UIViewController()
                let editor = SXXWNumberInput(text: "1234.50",theme: theme)
                editor.onTextChanged = { model.numberWrites.append($0) }
                editor.frame = CGRect(x: 20,y: 130,width: 320,height: 52)
                host.view.addSubview(editor)
            }
            let window = mount(host)
            defer { window.isHidden = true; window.rootViewController = nil }
            await requireEventually { self.find(SXXWNumberInput.self,in: host.view) != nil }
            let number = try XCTUnwrap(find(SXXWNumberInput.self,in: host.view))
            let field = number.input.textField
            XCTAssertTrue(field.becomeFirstResponder())
            let beforeGroup = try XCTUnwrap(field.position(from: field.beginningOfDocument,offset: 1))
            field.selectedTextRange = field.textRange(from: beforeGroup,to: beforeGroup)
            XCTAssertTrue(number.setText("1234.50"))
            XCTAssertEqual(number.input.selectedOffsets, NSRange(location: 1,length: 0))
            // Feed the native delegate and editing event for a forward deletion
            // of only the separator. UITextInput exposes only deleteBackward().
            let deletion = NSRange(location: 1,length: 1)
            XCTAssertTrue(field.delegate?.textField?(field,shouldChangeCharactersIn: deletion,replacementString: "") ?? false)
            field.text = usesSwiftUI ? "1234,50" : "1234.50"
            let rawCaret = try XCTUnwrap(field.position(from: field.beginningOfDocument,offset: 1))
            field.selectedTextRange = field.textRange(from: rawCaret,to: rawCaret)
            field.sendActions(for: .editingChanged)
            XCTAssertEqual(number.text, "1234.50")
            XCTAssertEqual(number.input.selectedOffsets, NSRange(location: 2,length: 0))
            XCTAssertTrue(model.numberWrites.isEmpty)

            field.deleteBackward()
            XCTAssertEqual(number.text, "1234.50")
            XCTAssertEqual(field.text, usesSwiftUI ? "1.234,50" : "1,234.50")
            XCTAssertEqual(number.input.selectedOffsets, NSRange(location: 1,length: 0))
            XCTAssertTrue(model.numberWrites.isEmpty)

            field.deleteBackward()
            XCTAssertEqual(number.text, "234.50")
            XCTAssertEqual(field.text, usesSwiftUI ? "234,50" : "234.50")
            XCTAssertEqual(number.input.selectedOffsets, NSRange(location: 0,length: 0))
            XCTAssertEqual(model.numberWrites, ["234.50"])
            XCTAssertTrue(field.isFirstResponder)
            XCTAssertTrue(find(SXXWNumberInput.self,in: host.view) === number)
            if usesSwiftUI { XCTAssertEqual(model.text, "234.50") }
        }
    }

    @MainActor func testP1InputPairReconcilesRejectedAndRewrittenBindings() async throws {
        let hostValue = P1BridgeModel(), theme = SXXWUIKitTheme()
        let second = Binding(get: { hostValue.second },set: { hostValue.second = $0.uppercased() })
        let view = SXXWInputPairView(first: .constant("Left"),second: second,theme: theme)
        let host = UIHostingController(rootView: view)
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWInputPair.self,in: host.view) != nil }
        let pair = try XCTUnwrap(find(SXXWInputPair.self,in: host.view))
        let firstEditor = pair.firstInput.textField,secondEditor = pair.secondInput.textField
        firstEditor.text = "Rejected"
        firstEditor.sendActions(for: .editingChanged)
        XCTAssertEqual(firstEditor.text, "Left")
        XCTAssertEqual(secondEditor.text, "Right")
        secondEditor.text = "changed"
        secondEditor.sendActions(for: .editingChanged)
        XCTAssertEqual(hostValue.second, "CHANGED")
        XCTAssertEqual(secondEditor.text, "CHANGED")
        XCTAssertEqual(firstEditor.text, "Left")
        XCTAssertTrue(pair.firstInput.textField === firstEditor)
        XCTAssertTrue(pair.secondInput.textField === secondEditor)
    }

    @MainActor func testP1NumberMarkedStateDefersFormattingAndKeepsLatestLocale() async throws {
        let model = P1BridgeModel(),theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin"))
        model.european = true
        let host = UIHostingController(rootView: P1BridgeHarness(model: model,theme: theme,kind: "number")),window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWNumberInput.self,in: host.view) != nil }
        let number = try XCTUnwrap(find(SXXWNumberInput.self,in: host.view)),field = number.input.textField
        // Exercise UIKit marked-state without a keyboard candidate session: the
        // simulator IME clears manually injected marked text before any host update.
        // Focus and the real keyboard are covered by the adjacent bridge/native tests.
        field.resignFirstResponder(); field.selectedTextRange = field.textRange(from: field.beginningOfDocument,to: field.endOfDocument)
        field.setMarkedText("12.345,60中",selectedRange: NSRange(location: 10,length: 0))
        XCTAssertNotNil(field.markedTextRange); let markedDisplay = field.text
        field.sendActions(for: .editingChanged); XCTAssertEqual(model.text,"1234.50"); XCTAssertEqual(field.text,markedDisplay)
        try await Task.sleep(nanoseconds: 200_000_000); XCTAssertNotNil(field.markedTextRange,"Native marked-state baseline before wrapper/theme mutation"); XCTAssertEqual(field.text,markedDisplay)
        model.european = false; try theme.controller.setMode(.dark)
        await requireEventually { number.numberFormat.decimalSeparator == "." }
        XCTAssertNotNil(field.markedTextRange); XCTAssertEqual(field.text,markedDisplay); XCTAssertFalse(number.setText("999")); XCTAssertEqual(field.text,markedDisplay)
        capture(window,"p1-number-native-marked-text",hierarchy: true)
        field.unmarkText(); field.sendActions(for: .editingChanged)
        await requireEventually { model.text == "12345.60" }
        XCTAssertEqual(number.input.text,"12,345.60"); XCTAssertTrue(number.input.textField === field)
    }
    @MainActor private func monthDay(_ id: String, in view: UIView) -> UIButton? {
        if view.accessibilityIdentifier == id { return view as? UIButton }
        for child in view.subviews {
            if let button = monthDay(id, in: child) { return button }
        }
        return nil
    }

    @MainActor func testThemeScopePrecedenceAndControllerUpdatesWithoutRemounting() async throws {
        let first = SXXWUIKitTheme()
        let second = SXXWUIKitTheme()
        let outer = SXXWUIKitTheme()
        let override = SXXWUIKitTheme()
        var page: SXXWThemeViewController?
        var native: SXXWBadge?
        func content(_ scope: SXXWUIKitTheme, explicit: SXXWUIKitTheme? = nil) -> some View {
            SXXWThemeScope(theme: outer) {
                VStack {
                    SXXWButtonView("Outer") {}
                    SXXWThemeScope(theme: scope) {
                        SXXWInputView(text: .constant("编辑状态"), theme: explicit).frame(height: 80)
                        SXXWThemedController(make: { theme in
                            let controller = SXXWThemeViewController(theme: theme)
                            page = controller
                            return controller
                        }, update: { $0.title = $0.theme.controller.configuration.mode.rawValue })
                        .frame(height: 40)
                        SXXWUIKitElement(make: { theme in
                            let badge = SXXWBadge("Badge", theme: theme)
                            native = badge
                            return badge
                        }, update: { $0.accessibilityValue = $0.theme.controller.configuration.mode.rawValue })
                    }
                }
            }
        }
        let host = UIHostingController(rootView: content(first))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { page?.theme === first && native?.theme === first }
        let controller = try XCTUnwrap(page)
        let badge = try XCTUnwrap(native)
        let input = try XCTUnwrap(find(SXXWInput.self, in: host.view))
        let button = try XCTUnwrap(findButton("Outer", in: host.view))
        XCTAssertTrue(button.theme === outer)
        XCTAssertTrue(input.theme === first)
        input.textField.becomeFirstResponder()
        let selection = input.selectedOffsets
        host.rootView = content(first, explicit: override)
        await requireEventually { input.theme === override }
        host.rootView = content(second, explicit: override)
        await requireEventually { controller.theme === second && badge.theme === second }
        XCTAssertTrue(input.theme === override)
        host.rootView = content(second)
        await requireEventually { input.theme === second }
        try second.controller.setMode(.dark)
        await requireEventually { controller.title == "dark" && badge.accessibilityValue == "dark" }
        XCTAssertTrue(button.theme === outer)
        XCTAssertTrue(page === controller && native === badge)
        XCTAssertTrue(find(SXXWInput.self, in: host.view) === input)
        XCTAssertTrue(input.textField.isFirstResponder)
        XCTAssertEqual(input.selectedOffsets, selection)
    }

    @MainActor func testUnscopedWrappersHaveStableIndependentFallbacks() async throws {
        func content(_ scope: SXXWUIKitTheme?) -> some View {
            VStack {
                SXXWButtonView("One") {}.environment(\.sxxwTheme, scope)
                SXXWButtonView("Two") {}
            }
        }
        let host = UIHostingController(rootView: content(nil))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.findButton("Two", in: host.view) != nil }
        let first = try XCTUnwrap(findButton("One", in: host.view))
        let second = try XCTUnwrap(findButton("Two", in: host.view))
        let one = first.theme, two = second.theme
        XCTAssertFalse(one === two)
        try one.controller.setMode(.dark)
        XCTAssertEqual(two.controller.configuration.mode, .system)
        let scoped = SXXWUIKitTheme()
        host.rootView = content(scoped)
        await requireEventually { first.theme === scoped && second.theme === two }
        host.rootView = content(nil)
        await requireEventually { first.theme === one && second.theme === two }
        XCTAssertEqual(first.overrideUserInterfaceStyle, .dark)
    }

    @MainActor func testMainTabHostingRestoresBothThemeEnvironmentPathsAndKeepsState() async throws {
        let scope = SXXWUIKitTheme(configuration: .init(mode: .light))
        let override = SXXWUIKitTheme(configuration: .init(mode: .dark))
        func content(_ scope: SXXWUIKitTheme?, explicit: SXXWUIKitTheme? = nil) -> some View {
            SXXWMainTabView(tabs: [.init(id: 1, title: "Home")], selection: .constant(1), theme: explicit) { _ in
                TabThemeProbe()
            }.environment(\.sxxwTheme, scope)
        }
        let host = UIHostingController(rootView: content(nil))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.findButton("system 0", in: host.view) != nil }
        let button = try XCTUnwrap(findButton("system 0", in: host.view))
        let fallback = button.theme
        button.activate()
        await requireEventually { button.title == "system 1" }
        host.rootView = content(scope)
        await requireEventually { button.theme === scope && button.title == "light 1" }
        host.rootView = content(scope, explicit: override)
        await requireEventually { button.theme === override && button.title == "dark 1" }
        host.rootView = content(scope)
        await requireEventually { button.theme === scope && button.title == "light 1" }
        try scope.controller.setMode(.dark)
        await requireEventually { button.title == "dark 1" }
        host.rootView = content(nil)
        await requireEventually { button.theme === fallback && button.title == "system 1" }
        XCTAssertTrue(findButton("system 1", in: host.view) === button)
    }

    @MainActor func testModalAndPopupRebindAlreadyPresentedNativeContent() async throws {
        let first = SXXWUIKitTheme()
        let second = SXXWUIKitTheme()
        let model = BridgeModel()
        func content(_ scope: SXXWUIKitTheme) -> some View {
            SXXWThemeScope(theme: scope) {
                VStack {
                    SXXWPopupButtonView<Void, SXXWInput>("Open", makeContent: {
                        SXXWInput(text: "Popup")
                    }, onResult: { _ in model.events.append("popup") })
                    SXXWModalHost<String>(isPresented: Binding(get: { model.presented }, set: { model.presented = $0 }),
                                          make: { result in
                        let dialog = SXXWDialogController<String>(title: "Modal", content: SXXWInput(text: "Modal"),
                                                                  onResult: result)
                        model.dialog = dialog
                        return dialog
                    }, onResult: { _ in model.events.append("modal") }).frame(width: 120, height: 40)
                }
            }
        }
        let host = UIHostingController(rootView: content(first))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { model.dialog?.viewIfLoaded?.window != nil }
        let dialog = try XCTUnwrap(model.dialog)
        let field = try XCTUnwrap(dialog.content as? SXXWInput)
        XCTAssertTrue(dialog.theme === first && field.theme === first)
        host.rootView = content(second)
        await requireEventually { dialog.theme === second && field.theme === second }
        XCTAssertTrue(model.dialog === dialog && model.events.isEmpty)
        dialog.cancel(.programmatic, animated: false)
        await requireEventually { model.events == ["modal"] }
        let trigger = try XCTUnwrap(find(SXXWPopupButton<Void>.self, in: host.view))
        XCTAssertTrue(trigger.show())
        let popup = try XCTUnwrap(trigger.activePopup)
        let editor = try XCTUnwrap(trigger.content as? SXXWInput)
        await requireEventually { editor.window != nil && editor.theme === second }
        host.rootView = content(first)
        await requireEventually { trigger.theme === first && popup.theme === first && editor.theme === first }
        XCTAssertTrue(trigger.activePopup === popup)
        XCTAssertEqual(editor.text, "Popup")
        trigger.close()
        await requireEventually { model.events == ["modal", "popup"] }
    }

    @MainActor func testMonthGridScopeReplacementAndLocalOverrides() async throws {
        var calendar = CatalogMonth()
        calendar.select(12)
        let first = SXXWUIKitTheme(configuration: try SXXWSystemTheme.configuration(tint: .systemBlue, onTint: .white))
        let style = try SXXWThemeOverrides(scalars: ["typography.titleMedium.size": 18])
        let second = SXXWUIKitTheme(configuration: try SXXWSystemTheme.configuration(
            tint: .systemOrange, onTint: .black, style: style))
        func content(_ scope: SXXWUIKitTheme, explicit: SXXWUIKitTheme? = nil,
                     tint: UIColor? = nil, ink: UIColor? = nil, disabled: Bool = false) -> some View {
            SXXWThemeScope(theme: scope) {
                SXXWMonthGridView(page: calendar.current, tintColor: tint, selectedTitleColor: ink, theme: explicit)
                    .disabled(disabled)
            }
        }
        let host = UIHostingController(rootView: content(first))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWMonthGrid.self, in: host.view) != nil }
        let grid = try XCTUnwrap(find(SXXWMonthGrid.self, in: host.view))
        let selected = try XCTUnwrap(monthDay("month-grid-2026-12-12", in: grid))
        let marked = try XCTUnwrap(monthDay("month-grid-2026-12-24", in: grid))
        func matches(_ theme: SXXWUIKitTheme) -> Bool {
            let palette = theme.resolve(for: grid.traitCollection)
            return grid.theme === theme && selected.isSelected &&
                marked.titleLabel?.font.pointSize == min(palette.font(.titleMedium).pointSize, 21) &&
                selected.currentTitleColor == palette.componentColor(.datePickerEndpointForeground) &&
                marked.currentTitleColor == palette.componentColor(.datePickerEndpoint)
        }
        XCTAssertTrue(matches(first))
        host.rootView = content(second)
        await requireEventually { matches(second) }
        host.rootView = content(second, explicit: first)
        await requireEventually { matches(first) }
        host.rootView = content(second, tint: .systemPurple, ink: .systemYellow)
        await requireEventually {
            grid.theme === second && marked.currentTitleColor == .systemPurple && selected.currentTitleColor == .systemYellow
        }
        host.rootView = content(second, disabled: true)
        await requireEventually { !grid.isEnabled && !marked.isEnabled && grid.selectedTitleColor == nil }
        host.rootView = content(second)
        await requireEventually { grid.isEnabled && matches(second) }
        try second.controller.update(SXXWSystemTheme.configuration(tint: .systemRed, onTint: .white).withMode(.dark))
        await requireEventually { grid.overrideUserInterfaceStyle == .dark && matches(second) }
        XCTAssertTrue(find(SXXWMonthGrid.self, in: host.view) === grid)
        XCTAssertTrue(monthDay("month-grid-2026-12-12", in: grid) === selected)
    }

    @MainActor func testMonthGridFallbackBelongsToEachMountedGrid() async throws {
        let calendar = CatalogMonth()
        func content(_ theme: SXXWUIKitTheme?) -> some View {
            VStack {
                SXXWMonthGridView(page: calendar.current).environment(\.sxxwTheme, theme)
                SXXWMonthGridView(page: calendar.current)
            }
        }
        let host = UIHostingController(rootView: content(nil))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        func grids(_ root: UIView) -> [SXXWMonthGrid] {
            if let grid = root as? SXXWMonthGrid { return [grid] }
            return root.subviews.flatMap(grids)
        }
        await requireEventually { grids(host.view).count == 2 }
        let pair = grids(host.view)
        let first = try XCTUnwrap(pair.first), second = try XCTUnwrap(pair.last)
        let firstTheme = first.theme, secondTheme = second.theme
        XCTAssertFalse(firstTheme === secondTheme)
        let scoped = SXXWUIKitTheme()
        host.rootView = content(scoped)
        await requireEventually { first.theme === scoped && second.theme === secondTheme }
        host.rootView = content(nil)
        await requireEventually { first.theme === firstTheme && second.theme === secondTheme }
    }

    @MainActor func testMonthGridControlledRequestsEnvironmentAndRemoval() async throws {
        let model = P1BridgeModel(), theme = SXXWUIKitTheme()
        model.accepts = false
        model.monthGrid.select(12)
        let host = UIHostingController(rootView: MonthGridHarness(model: model, theme: theme))
        let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWMonthGrid.self, in: host.view) != nil }
        let grid = try XCTUnwrap(find(SXXWMonthGrid.self, in: host.view))
        let selected = try XCTUnwrap(monthDay("month-grid-2026-12-12", in: grid))
        let target = try XCTUnwrap(monthDay("month-grid-2026-12-6", in: grid))
        XCTAssertTrue(selected.isSelected)
        XCTAssertEqual(grid.tintColor, .systemIndigo)
        XCTAssertEqual(selected.currentTitleColor, .systemYellow)
        model.selectedTitleColor = nil
        let fallback = theme.resolve(for: grid.traitCollection).componentColor(.datePickerEndpointForeground)
        await requireEventually { grid.selectedTitleColor == nil && selected.currentTitleColor == fallback }
        XCTAssertEqual(grid.bounds.height, grid.intrinsicContentSize.height, accuracy: 0.5)
        XCTAssertTrue(model.events.isEmpty)
        target.sendActions(for: .touchUpInside)
        XCTAssertTrue(grid.accessibilityScroll(.left))
        XCTAssertEqual(model.events, ["initial:day:6", "initial:page:1"])
        XCTAssertTrue(selected.isSelected)
        XCTAssertFalse(target.isSelected)

        model.accepts = true
        model.callback = "new"
        model.monthGrid.select(17)
        model.width = 308
        model.direction = .rightToLeft
        model.reduced = true
        try theme.controller.setMode(.dark)
        await requireEventually {
            grid.bounds.width == 308 && grid.prefersReducedMotion &&
            grid.effectiveUserInterfaceLayoutDirection == .rightToLeft &&
            monthDay("month-grid-2026-12-17", in: grid)?.isSelected == true
        }
        XCTAssertTrue(find(SXXWMonthGrid.self, in: host.view) === grid)
        XCTAssertTrue(monthDay("month-grid-2026-12-6", in: grid) === target)
        XCTAssertEqual(grid.overrideUserInterfaceStyle, .dark)
        XCTAssertEqual(model.events.count, 2)
        target.sendActions(for: .touchUpInside)
        await requireEventually { target.isSelected }
        XCTAssertTrue(grid.accessibilityScroll(.right))
        await requireEventually { monthDay("month-grid-2027-1-6", in: grid) != nil && model.monthGrid.month.year == 2027 }
        XCTAssertEqual(model.events, ["initial:day:6", "initial:page:1", "new:day:6", "new:page:1"])
        model.enabled = false
        await requireEventually { !grid.isEnabled }
        XCTAssertFalse(grid.accessibilityScroll(.left))
        XCTAssertEqual(model.events.count, 4)
        model.mounted = false
        await requireEventually { grid.window == nil && grid.onSelect == nil && grid.onPage == nil }
    }

    @MainActor func testP1InlineDateDraftThemeHostRefusalAndExternalConstraintUpdate() async throws {
        let model = P1BridgeModel(),theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin")),day7 = try SXXWCivilDate(key: "2026-12-07"),day8 = try SXXWCivilDate(key: "2026-12-08")
        let host = UIHostingController(rootView: P1BridgeHarness(model: model,theme: theme,kind: "date")),window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWDateCalendar.self,in: host.view) != nil }
        let calendar = try XCTUnwrap(find(SXXWDateCalendar.self,in: host.view)),original = model.date
        calendar.select(day7); XCTAssertEqual(model.date,original); try theme.controller.setMode(.dark)
        try await Task.sleep(nanoseconds: 100_000_000); XCTAssertEqual(calendar.draft.start,day7); XCTAssertTrue(find(SXXWDateCalendar.self,in: host.view) === calendar)
        model.accepts = false; try await Task.sleep(nanoseconds: 100_000_000); calendar.confirmSelection()
        XCTAssertEqual(model.writes,1); XCTAssertEqual(model.date,original); XCTAssertEqual(calendar.draft.start,original)
        model.accepts = true; try await Task.sleep(nanoseconds: 100_000_000); calendar.select(day7); calendar.confirmSelection()
        await requireEventually { model.date == day7 }; XCTAssertEqual(calendar.draft.committedDate,day7)
        calendar.select(day8); model.constraints = try .init(disabledDates: [day8]); await requireEventually { !calendar.confirmButton.isEnabled }
        XCTAssertEqual(calendar.draft.start,day8); XCTAssertEqual(calendar.draft.committedDate,day7); calendar.confirmSelection(); XCTAssertEqual(model.writes,2)
        model.date = try .init(key: "2026-12-12"); await requireEventually { calendar.draft.start == model.date }
        XCTAssertTrue(calendar.confirmButton.isEnabled); capture(window,"p1-swiftui-date-host-draft",hierarchy: true)
    }
    @MainActor func testP1InlineRangeDisabledCrossingResetsAnchorAndCancelKeepsCommit() async throws {
        let model = P1BridgeModel(),theme = SXXWUIKitTheme(),host = UIHostingController(rootView: P1BridgeHarness(model: P1BridgeModel(),theme: SXXWUIKitTheme(),kind: "range"))
        host.rootView = P1BridgeHarness(model: model,theme: theme,kind: "range"); let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWDateCalendar.self,in: host.view) != nil }; let calendar = try XCTUnwrap(find(SXXWDateCalendar.self,in: host.view)),committed = model.range
        calendar.select(try .init(key: "2026-12-08")); calendar.select(try .init(key: "2026-12-12")); XCTAssertEqual(calendar.draft.start?.day,12); XCTAssertNil(calendar.draft.end); XCTAssertFalse(calendar.confirmButton.isEnabled)
        calendar.select(try .init(key: "2026-12-14")); XCTAssertTrue(calendar.confirmButton.isEnabled); XCTAssertEqual(model.range,committed)
        calendar.cancelSelection(); XCTAssertEqual(calendar.draft.range,committed); XCTAssertEqual(model.writes,0)
        calendar.select(try .init(key: "2026-12-12")); calendar.select(try .init(key: "2026-12-12")); calendar.confirmSelection(); await requireEventually { model.range?.start.day == 12 }; XCTAssertEqual(model.range?.start,model.range?.end); XCTAssertEqual(model.writes,1)
        capture(window,"p1-swiftui-range-same-day",hierarchy: true)
    }
    @MainActor func testP1PopupSwiftUIContentLatestResultAndDismantleOnceAfterRemoval() async throws {
        let model = P1BridgeModel(),theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin")),host = UIHostingController(rootView: P1BridgeHarness(model: P1BridgeModel(),theme: SXXWUIKitTheme(),kind: "popup"))
        host.rootView = P1BridgeHarness(model: model,theme: theme,kind: "popup"); let window = mount(host)
        defer { window.isHidden = true; window.rootViewController = nil }
        await requireEventually { self.find(SXXWPopupButton<String>.self,in: host.view) != nil }; let trigger = try XCTUnwrap(find(SXXWPopupButton<String>.self,in: host.view)),content = trigger.content
        XCTAssertTrue(trigger.show()); let first = try XCTUnwrap(trigger.activePopup); model.popup = first
        await requireEventually { first.view.window != nil }; XCTAssertEqual(first.presentationFraction,1)
        let field = try XCTUnwrap(find(SXXWInput.self,in: content)); _ = field.setText("保留中文123")
        model.callback = "latest"; try theme.controller.setMode(.dark); try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(trigger.content === content); XCTAssertEqual(field.text,"保留中文123"); capture(window,"p1-swiftui-popup-keyboard-content",hierarchy: true)
        first.finish(.value("one")); await requireEventually { model.events.count == 1 }; XCTAssertEqual(model.events,["latest"]); XCTAssertFalse(model.resultBeforeRemoval)
        first.cancel(.backdrop); XCTAssertEqual(model.events.count,1); XCTAssertTrue(trigger.show()); let second = try XCTUnwrap(trigger.activePopup); model.popup = second
        await requireEventually { second.view.window != nil }; XCTAssertEqual(field.text,"保留中文123")
        model.mounted = false; await requireEventually { model.events.count == 2 }; XCTAssertEqual(model.results,[.hostRemoved]); XCTAssertFalse(model.resultBeforeRemoval); second.cancel(.escape); XCTAssertEqual(model.events.count,2)
    }
    @MainActor func testP1DatePanelActual160120TransitionAndReducedExitResultOnce() async throws {
        let theme = SXXWUIKitTheme(configuration: .init(fontFamily: "NotoSansSC-Thin")),host = UIViewController(),window = mount(host),anchor = SXXWButton("日期",theme: theme)
        host.view.addSubview(anchor); anchor.frame = CGRect(x: 20,y: 130,width: 160,height: 44)
        defer { window.isHidden = true; window.rootViewController = nil }
        var results = 0,removed = false,now: CFTimeInterval = 0
        let panel = SXXWDatePickerController(date: try .init(key: "2026-12-03"),initialMonth: try .init(key: "2026-12-01"),confirmTitle: "确认",cancelTitle: "取消",theme: theme) { _ in results += 1; removed = host.presentedViewController == nil }
        let clock = (panel as SXXWPopupController<SXXWCivilDate>).transitionMotion; clock.automaticallyTicks = false; clock.timeSource = { now }
        XCTAssertTrue(panel.present(from: host,anchor: anchor)); await requireEventually { clock.contains("popup") }; now = 0.04; clock.sampleNow(); XCTAssertGreaterThan(panel.body.alpha,0); XCTAssertLessThan(panel.body.alpha,1); capture(window,"p1-date-panel-40ms",hierarchy: true)
        now = 0.08; clock.sampleNow()
        XCTAssertGreaterThan(panel.body.alpha,0); XCTAssertLessThan(panel.body.alpha,1); XCTAssertGreaterThan(panel.body.transform.a,0.96); XCTAssertLessThan(panel.body.transform.a,1); XCTAssertEqual(panel.body.bounds.width,268,accuracy: 0.1); capture(window,"p1-date-panel-80ms",hierarchy: true)
        let midpoint = panel.body.alpha; now = 0.12; clock.sampleNow(); XCTAssertGreaterThan(panel.body.alpha,midpoint); XCTAssertLessThan(panel.body.alpha,1); capture(window,"p1-date-panel-120ms",hierarchy: true)
        now = 0.16; clock.sampleNow(); XCTAssertEqual(panel.body.alpha,1); panel.calendar.select(try .init(key: "2026-12-07")); panel.calendar.confirmSelection(); XCTAssertEqual(results,0)
        now = 0.22; clock.sampleNow(); XCTAssertGreaterThan(panel.body.alpha,0); XCTAssertLessThan(panel.body.alpha,1); XCTAssertEqual(results,0); capture(window,"p1-date-panel-exit-60ms",hierarchy: true)
        panel.prefersReducedMotion = true; await requireEventually { results == 1 }; XCTAssertTrue(removed); XCTAssertNil(panel.presentingViewController); panel.cancel(.backdrop); XCTAssertEqual(results,1)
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
