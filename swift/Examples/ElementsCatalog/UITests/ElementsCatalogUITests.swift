import XCTest

final class ElementsCatalogUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }
    @MainActor func testUIKitInputRetainsChineseAndKeyboardAcrossAppearanceChanges() {
        let app = launch("input")
        let input = app.textFields["elements-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 10)); input.tap(); input.typeText("中文控件123")
        XCTAssertEqual(input.value as? String, "中文控件123")
        let toggle = app.buttons["elements-theme-toggle"]
        XCTAssertTrue(toggle.exists); toggle.tap()
        XCTAssertEqual(input.value as? String, "中文控件123"); XCTAssertTrue(app.keyboards.firstMatch.exists)
        capture(app, "uikit-input-dark")
        toggle.tap(); XCTAssertEqual(input.value as? String, "中文控件123")
        capture(app, "uikit-input-light")
    }
    @MainActor func testSwiftUIInputUsesStableNativeEditingObjectAcrossAppearanceChanges() {
        let app = launch("input", swiftUI: true)
        let input = app.textFields.element(boundBy: 0)
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertLessThan(input.frame.midY, app.frame.maxY - 100, "The first input must be visible, not inside a stretched empty preview")
        input.tap(); input.typeText("封装输入123")
        XCTAssertEqual(input.value as? String, "封装输入123")
        let toggle = app.buttons["elements-theme-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5)); toggle.tap()
        XCTAssertEqual(input.value as? String, "封装输入123"); XCTAssertTrue(app.keyboards.firstMatch.exists)
        capture(app, "swiftui-input-dark")
    }
    @MainActor func testDialogKeyboardAvoidanceAndCancelResult() {
        let app = launch("dialog")
        let open = app.buttons["elements-open-dialog"]
        XCTAssertTrue(open.waitForExistence(timeout: 10)); open.tap()
        let input = app.textFields.element(boundBy: 0)
        XCTAssertTrue(input.waitForExistence(timeout: 5)); input.tap(); input.typeText("弹层输入123")
        let cancel = app.buttons["取消"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5)); XCTAssertTrue(cancel.isHittable)
        capture(app, "uikit-dialog-keyboard")
        cancel.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        waitForLabel(app.staticTexts["elements-events"],containing: "取消")
        capture(app, "uikit-dialog-cancelled")
    }
    @MainActor func testSwiftUICheckboxControlledValueSurvivesThemeUpdate() {
        let app = launch("checkbox", swiftUI: true)
        let checkbox = app.buttons["交互选项"].firstMatch
        XCTAssertTrue(checkbox.waitForExistence(timeout: 10)); XCTAssertFalse(checkbox.isSelected)
        checkbox.tap(); XCTAssertTrue(checkbox.isSelected)
        app.buttons["elements-theme-toggle"].tap(); XCTAssertTrue(checkbox.isSelected)
        capture(app, "swiftui-checkbox-dark")
    }
    @MainActor func testSecureVisibilityKeepsTextAndAcceptsFurtherKeyboardInput() {
        let app = launch("secureInput")
        let secure = app.secureTextFields["elements-secure"]
        XCTAssertTrue(secure.waitForExistence(timeout: 10)); secure.tap(); secure.typeText("Safe123")
        app.buttons["切换文本显示"].tap()
        let visible = app.textFields["elements-secure"]
        XCTAssertTrue(visible.waitForExistence(timeout: 5)); XCTAssertEqual(visible.value as? String, "Safe123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        visible.typeText("Next")
        XCTAssertEqual(visible.value as? String, "Safe123Next")
        capture(app, "uikit-secure-visible-continued-input")
    }
    @MainActor func testMenuCancellationDoesNotSelectAndSelectionReturnsTypedOption() {
        let app = launch("menu")
        let trigger = app.buttons["选择一项"].firstMatch
        XCTAssertTrue(trigger.waitForExistence(timeout: 10))
        let events = app.staticTexts["elements-events"]
        let before = events.label
        trigger.tap(); XCTAssertTrue(app.buttons["选项二"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.2)).tap()
        XCTAssertEqual(events.label, before)
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"),object: app.buttons["选项二"].firstMatch)
        XCTAssertEqual(XCTWaiter.wait(for: [gone],timeout: 5),.completed)
        trigger.tap(); let second = app.buttons["选项二"].firstMatch
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        XCTAssertTrue(second.isHittable,"Visible enabled menu row must be hittable; frame=\(second.frame)")
        second.tap()
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@","选项二"),object: events)
        let selectedResult = XCTWaiter.wait(for: [selected],timeout: 5)
        XCTAssertEqual(selectedResult,.completed)
        capture(app, "uikit-menu-selected")
    }
    @MainActor func testChoiceSheetCancelDoesNotCommitSelection() {
        let app = launch("sheet")
        let choices = app.buttons["elements-open-choices"]
        XCTAssertTrue(choices.waitForExistence(timeout: 10)); choices.tap()
        let cancel = app.buttons["取消选择"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5)); cancel.tap()
        waitForLabel(app.staticTexts["elements-events"],containing: "取消")
        capture(app, "uikit-choice-cancelled")
    }
    @MainActor func testSkeletonRetainsContentAcrossLoadingAndThemeChanges() {
        let app = launch("skeleton")
        let input = app.textFields["elements-skeleton-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 10)); input.tap(); input.typeText("123")
        XCTAssertEqual(input.value as? String, "保留的内容123")
        app.buttons["elements-skeleton-toggle"].tap()
        XCTAssertFalse(input.exists); XCTAssertFalse(app.keyboards.firstMatch.exists)
        app.buttons["elements-theme-toggle"].tap()
        app.buttons["elements-skeleton-toggle"].tap()
        XCTAssertTrue(input.waitForExistence(timeout: 5)); XCTAssertEqual(input.value as? String, "保留的内容123")
        capture(app, "uikit-skeleton-retained-dark")
        app.terminate()
        let wrapper = launch("skeleton", swiftUI: true)
        let content = wrapper.staticTexts["当前次数：0"].firstMatch
        XCTAssertFalse(content.exists)
        let toggle = wrapper.buttons["切换骨架"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10)); toggle.tap()
        XCTAssertTrue(content.waitForExistence(timeout: 5))
        wrapper.buttons["elements-theme-toggle"].tap(); XCTAssertTrue(content.exists)
        toggle.tap(); XCTAssertFalse(content.exists)
        toggle.tap(); XCTAssertTrue(content.waitForExistence(timeout: 5))
        capture(wrapper, "swiftui-skeleton-retained-dark")
    }
    @MainActor func testTabLabelsKeepControlledSelectionAcrossThemeAndMissingValue() {
        for wrapper in [true,false] {
            let app = launch("tabBar",swiftUI: wrapper)
            let title = wrapper ? "第二个较长标签" : "选项二"
            let second = app.buttons[title].firstMatch
            XCTAssertTrue(second.waitForExistence(timeout: 10)); second.tap()
            XCTAssertTrue(second.isSelected)
            app.buttons["elements-theme-toggle"].tap(); XCTAssertTrue(second.isSelected)
            capture(app,(wrapper ? "swiftui-" : "uikit-")+"tab-label-selected-dark")
            app.buttons[wrapper ? "设置未匹配值" : "设置失配值"].tap()
            XCTAssertFalse(second.isSelected)
            let first = app.buttons[wrapper ? "第一个较长标签" : "选项一"].firstMatch
            XCTAssertFalse(first.isSelected)
            app.terminate()
        }
    }
    @MainActor func testGlassBottomBarSwiftUIAndUIKitTapDragAndHostControl() {
        for wrapper in [true,false] {
            let app = launch("liquidGlassTabBar",swiftUI: wrapper)
            let status = app.staticTexts["elements-glass-status"]
            XCTAssertTrue(status.waitForExistence(timeout: 10))
            let discover = app.buttons["发现"].firstMatch
            XCTAssertTrue(discover.waitForExistence(timeout: 5)); XCTAssertTrue(discover.isHittable)
            discover.tap(); waitForLabel(status,containing: "发现 · 选择事件：1")
            discover.tap(); waitForLabel(status,containing: "发现 · 选择事件：2")
            app.buttons["允许切换"].tap()
            app.buttons["我的"].firstMatch.tap(); waitForLabel(status,containing: "发现 · 选择事件：3")
            app.buttons["elements-glass-programmatic"].tap(); waitForLabel(status,containing: "动态 · 选择事件：3")
            app.buttons["允许切换"].tap()
            let active = app.buttons["动态"].firstMatch, last = app.buttons["我的"].firstMatch
            XCTAssertTrue(active.isHittable); XCTAssertTrue(last.isHittable)
            active.press(forDuration: 0.05,thenDragTo: last)
            waitForLabel(status,containing: "我的 · 选择事件：4")
            app.buttons["减弱动画"].tap()
            app.buttons["elements-glass-theme-toggle"].tap()
            XCTAssertTrue(last.isSelected)
            capture(app,(wrapper ? "swiftui-" : "uikit-")+"glass-dark-selected")
            app.terminate()
        }
    }
    @MainActor func testAllTwentyPagesInBothHostsLaunchAndRender() {
        let pages = ["button", "iconButton", "input", "searchInput", "secureInput", "checkbox", "toggle", "segmented", "card", "badge", "divider", "state", "skeleton", "progress", "dialog", "sheet", "menu", "appBar", "tabBar", "overlay"]
        for wrapper in [false, true] {
            for page in pages {
                let app = launch(page, swiftUI: wrapper)
                XCTAssertTrue(app.buttons["elements-theme-toggle"].waitForExistence(timeout: 10), "Missing header on \(page)")
                XCTAssertEqual(app.state, .runningForeground)
                capture(app, (wrapper ? "swiftui-" : "uikit-") + page)
                app.terminate()
            }
        }
    }
    @MainActor func testP1AllElevenPagesBothHostsRenderChineseLightAndDark() {
        let pages = ["radio","mixedCheckbox","slider","numberInput","inputPair","datePicker","dateRangePicker","popup","tooltip","valueProgress","countBadge"]
        for wrapper in [true,false] {
            for page in pages {
                let app = launch(page,swiftUI: wrapper)
                XCTAssertTrue(app.buttons["暗色"].firstMatch.waitForExistence(timeout: 10),"Missing P1 controls on \(page)")
                XCTAssertTrue(app.buttons["允许宿主更新"].firstMatch.exists)
                capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+page+"-light")
                app.buttons["暗色"].firstMatch.tap()
                capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+page+"-dark")
                XCTAssertEqual(app.state,.runningForeground); app.terminate()
            }
        }
    }
    @MainActor func testP1MixedCheckboxNativeCyclesAndRejectsHostInBothHosts() {
        for wrapper in [true,false] {
            let app = launch("mixedCheckbox",swiftUI: wrapper),check = app.buttons["三态选项"].firstMatch
            XCTAssertTrue(check.waitForExistence(timeout: 10)); check.tap()
            XCTAssertFalse(check.isSelected); check.tap(); XCTAssertTrue(check.isSelected); check.tap(); XCTAssertFalse(check.isSelected); XCTAssertEqual(check.value as? String,wrapper ? "Mixed" : "混合")
            app.buttons["允许宿主更新"].firstMatch.tap(); check.tap(); XCTAssertFalse(check.isSelected); XCTAssertEqual(check.value as? String,wrapper ? "Mixed" : "混合")
            app.buttons["暗色"].firstMatch.tap(); XCTAssertFalse(check.isSelected); XCTAssertEqual(check.value as? String,wrapper ? "Mixed" : "混合")
            capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"mixed-rejected-dark"); app.terminate()
        }
    }
    @MainActor func testP1PopupNativeKeyboardRetentionCancelAndValueInBothHosts() {
        for wrapper in [true,false] {
            let app = launch("popup",swiftUI: wrapper),open = app.buttons["打开弹出层"].firstMatch
            XCTAssertTrue(open.waitForExistence(timeout: 10)); open.tap()
            let input = app.textFields.firstMatch; XCTAssertTrue(input.waitForExistence(timeout: 5)); input.tap(); input.typeText("中文弹层123")
            XCTAssertEqual(input.value as? String,"中文弹层123")
            let done = app.buttons["完成选择"].firstMatch; XCTAssertTrue(done.isHittable); capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"popup-keyboard")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.97,dy: 0.14)).tap()
            waitForLabel(app.staticTexts["p1-events"],containing: "弹层取消")
            open.tap(); XCTAssertTrue(input.waitForExistence(timeout: 5)); XCTAssertEqual(input.value as? String,"中文弹层123")
            done.tap(); waitForLabel(app.staticTexts["p1-events"],containing: "弹层选择")
            capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"popup-result"); app.terminate()
        }
    }
    @MainActor func testP1DateNativeDraftCancelConfirmInBothHosts() {
        for wrapper in [true,false] {
            let app = launch("datePicker",swiftUI: wrapper),open = app.buttons["2026-12-03"].firstMatch
            XCTAssertTrue(open.waitForExistence(timeout: 10)); if !open.isHittable { app.swipeUp() }; open.tap()
            let day = app.buttons["2026-12-07"].firstMatch; XCTAssertTrue(day.waitForExistence(timeout: 5)); day.tap()
            let cancel = app.buttons["取消日期"].firstMatch; XCTAssertTrue(cancel.isHittable); capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"date-draft")
            cancel.tap(); XCTAssertTrue(open.waitForExistence(timeout: 5)); XCTAssertTrue(open.isHittable)
            open.tap(); XCTAssertTrue(day.waitForExistence(timeout: 5)); day.tap(); app.buttons["确认日期"].firstMatch.tap()
            let committed = app.buttons["2026-12-07"].firstMatch; XCTAssertTrue(committed.waitForExistence(timeout: 5))
            waitForLabel(app.staticTexts["p1-events"],containing: "日期确认请求")
            capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"date-confirmed"); app.terminate()
        }
    }
    @MainActor func testP1ManualLeavesAndPairVisibleGeometryBothHostsAndAppearances() {
        for wrapper in [true,false] {
            for page in ["slider","valueProgress","countBadge","inputPair"] {
                for appearance in ["亮色","暗色"] {
                    let app = launch(page,swiftUI: wrapper)
                    XCTAssertTrue(app.buttons[appearance].firstMatch.waitForExistence(timeout: 10)); app.buttons[appearance].firstMatch.tap()
                    app.swipeUp()
                    func element(_ label: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: label).firstMatch }
                    func assertVisible(_ view: XCUIElement,minimumWidth: CGFloat,minimumHeight: CGFloat) {
                        XCTAssertTrue(view.waitForExistence(timeout: 5)); XCTAssertGreaterThanOrEqual(view.frame.width,minimumWidth); XCTAssertGreaterThanOrEqual(view.frame.height,minimumHeight)
                        XCTAssertGreaterThanOrEqual(view.frame.minY,app.frame.minY); XCTAssertLessThan(view.frame.maxY,app.frame.maxY-80,"Whole control must be visible above the host tabs")
                    }
                    switch page {
                    case "slider":
                        let slider = element("P1滑杆"); assertVisible(slider,minimumWidth: 200,minimumHeight: 44)
                        let caption = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@",wrapper ? "0/3/6/9/10 网格" : "0/3/6/9/10网格")).firstMatch
                        XCTAssertTrue(caption.exists); XCTAssertGreaterThanOrEqual(caption.frame.minY,slider.frame.maxY)
                    case "valueProgress":
                        assertVisible(element("线形进度"),minimumWidth: 80,minimumHeight: 4)
                        assertVisible(element("圆形进度"),minimumWidth: 24,minimumHeight: 24)
                    case "countBadge":
                        assertVisible(element(wrapper ? "1条示例更新" : "示例更新"),minimumWidth: 18,minimumHeight: 18)
                        assertVisible(element("有示例更新"),minimumWidth: 8,minimumHeight: 8)
                    default:
                        let first = app.textFields["第一输入"],second = app.textFields["第二输入"]
                        // XCUI exposes the native editing row; each surrounding input has
                        // a 44pt container and 12pt horizontal insets (Apphost asserts it).
                        assertVisible(first,minimumWidth: 1,minimumHeight: 1); assertVisible(second,minimumWidth: 1,minimumHeight: 1)
                        XCTAssertEqual(first.frame.width+24,240,accuracy: 1); XCTAssertEqual(second.frame.width+24,96,accuracy: 1)
                        XCTAssertGreaterThan(second.frame.minY,first.frame.minY)
                        let caption = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@",wrapper ? "240 + 8 + 96" : "240+8+96")).firstMatch
                        XCTAssertTrue(caption.exists); XCTAssertGreaterThanOrEqual(caption.frame.minY,second.frame.maxY)
                    }
                    capture(app,(wrapper ? "p1-leaf-swiftui-" : "p1-leaf-uikit-")+page+(appearance == "暗色" ? "-dark" : "-light")); app.terminate()
                }
            }
        }
    }
    @MainActor private func launch(_ page: String, swiftUI: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--page", page]
        if swiftUI { app.launchArguments.append("--swiftui") }
        app.launch(); return app
    }
    @MainActor private func waitForLabel(_ element: XCUIElement,containing value: String) {
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@",value),object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [changed],timeout: 5),.completed)
    }
    @MainActor private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot()); attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
}
