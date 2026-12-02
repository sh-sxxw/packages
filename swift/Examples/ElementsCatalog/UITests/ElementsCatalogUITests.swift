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
