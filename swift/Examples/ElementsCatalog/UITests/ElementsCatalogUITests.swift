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
    @MainActor func testNativeMainTabSwiftUIAndUIKitSelectionAndHostControl() {
        for wrapper in [true, false] {
            let app = launch("liquidGlassTabBar",swiftUI: wrapper)
            let status = app.staticTexts["elements-glass-status"].firstMatch
            XCTAssertTrue(status.waitForExistence(timeout: 10))

            func tapTab(_ id: String, titled title: String) {
                let elements = app.descendants(matching: .any)
                let identified = elements.matching(identifier: "elements-main-tab-\(id)").firstMatch
                let matchingTitle = NSPredicate(format: "label == %@ AND identifier != %@", title, "elements-glass-page-\(id)")
                let tab = identified.exists && identified.isHittable
                    ? identified
                    : elements.matching(matchingTitle).firstMatch
                XCTAssertTrue(tab.waitForExistence(timeout: 5), "Missing native tab \(title)")
                tab.tap()
            }

            func expectPage(_ id: String, title: String, events: Int, file: StaticString = #filePath, line: UInt = #line) {
                let heading = app.descendants(matching: .any).matching(identifier: "elements-glass-page-\(id)").firstMatch
                XCTAssertTrue(heading.waitForExistence(timeout: 5), "Missing page \(title)", file: file, line: line)
                waitForLabel(status, containing: "\(title) · 选择事件：\(events)")
            }

            expectPage("home", title: "首页", events: 0)
            let hostTabs = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label IN %@", ["UIKit 原生", "SwiftUI 封装"]))
            XCTAssertFalse(hostTabs.allElementsBoundByIndex.contains { $0.isHittable },
                           "Catalog host tabs must be hidden while showing the main tabs")
            tapTab("discover", titled: "发现")
            expectPage("discover", title: "发现", events: 1)
            tapTab("discover", titled: "发现")
            expectPage("discover", title: "发现", events: 2)

            let acceptsChanges = app.buttons["允许切换"].firstMatch
            acceptsChanges.tap()
            tapTab("profile", titled: "我的")
            expectPage("discover", title: "发现", events: 3)

            app.buttons["elements-glass-programmatic"].firstMatch.tap()
            expectPage("activity", title: "动态", events: 3)
            acceptsChanges.tap()
            tapTab("profile", titled: "我的")
            expectPage("profile", title: "我的", events: 4)

            let host = wrapper ? "swiftui" : "uikit"
            capture(app, host + "-native-main-tab-light-selected")
            app.buttons["elements-glass-theme-toggle"].firstMatch.tap()
            expectPage("profile", title: "我的", events: 4)
            capture(app, host + "-native-main-tab-dark-selected")

            app.navigationBars.buttons["BackButton"].firstMatch.tap()
            XCTAssertTrue(hostTabs.firstMatch.waitForExistence(timeout: 5))
            XCTAssertTrue(hostTabs.allElementsBoundByIndex.contains { $0.isHittable },
                          "Catalog host tabs must return when leaving the main tabs")
            app.terminate()
        }
    }
    @MainActor func testExpandableFrequenciesInBothHosts() {
        for wrapper in [false, true] {
            let app = launch("table", swiftUI: wrapper)
            let host = wrapper ? "swiftui" : "uikit"
            let reminders = app.switches["reading.reminders.toggle"]
            XCTAssertTrue(reminders.waitForExistence(timeout: 10))
            reminders.tap()
            let frequency = app.cells["reading.frequency"]
            frequency.tap()
            let daily = app.cells["reading.daily"]
            let more = app.cells["reading.more"]
            let weekly = app.cells["reading.weekly"]
            XCTAssertTrue(more.waitForExistence(timeout: 5))
            XCTAssertTrue(daily.isSelected)
            XCTAssertFalse(weekly.exists)
            capture(app, host + "-choice-collapsed")
            more.tap()
            XCTAssertTrue(weekly.waitForExistence(timeout: 5))
            XCTAssertFalse(app.cells["reading.monthly"].isEnabled)
            weekly.tap()
            XCTAssertTrue(weekly.isSelected)
            XCTAssertFalse(daily.isSelected)
            capture(app, host + "-choice-expanded")
            more.tap()
            XCTAssertFalse(weekly.exists)
            XCTAssertFalse(daily.isSelected)
            more.tap()
            XCTAssertTrue(weekly.isSelected)
            app.buttons["elements-theme-toggle"].tap()
            XCTAssertTrue(weekly.isSelected)
            capture(app, host + "-choice-expanded-dark")
            app.navigationBars.buttons["BackButton"].firstMatch.tap()
            XCTAssertTrue(frequency.waitForExistence(timeout: 5))
            XCTAssertEqual(frequency.value as? String, "每周摘要")
            app.terminate()
        }
    }

    @MainActor func testBusinessTableInBothHosts() {
        for wrapper in [false, true] {
            let app = launch("table", swiftUI: wrapper)
            let host = wrapper ? "swiftui" : "uikit"
            let popular = app.cells["reading.popular"]
            let reminders = app.switches["reading.reminders.toggle"]
            let frequency = app.cells["reading.frequency"]
            XCTAssertTrue(popular.waitForExistence(timeout: 10))
            XCTAssertTrue(reminders.waitForExistence(timeout: 5))
            XCTAssertEqual(reminders.value as? String, "0")
            XCTAssertFalse(popular.isSelected)
            XCTAssertEqual(frequency.value as? String, "每日摘要")
            popular.tap()
            XCTAssertTrue(popular.isSelected)
            reminders.tap()
            XCTAssertEqual(reminders.value as? String, "1")
            capture(app, host + "-table-light")

            frequency.tap()
            let instant = app.cells["reading.instant"]
            XCTAssertTrue(instant.waitForExistence(timeout: 5))
            instant.tap()
            XCTAssertTrue(instant.isSelected)
            app.buttons["elements-theme-toggle"].tap()
            XCTAssertTrue(instant.isSelected)
            capture(app, host + "-table-frequency-dark")
            app.navigationBars.buttons["BackButton"].firstMatch.tap()
            XCTAssertTrue(frequency.waitForExistence(timeout: 5))
            XCTAssertEqual(reminders.value as? String, "1")
            XCTAssertTrue(popular.isSelected)
            XCTAssertEqual(frequency.value as? String, "即时提醒")
            capture(app, host + "-table-dark")

            let reset = app.cells["reading.reset"]
            if !reset.isHittable { app.tables.firstMatch.swipeUp() }
            reset.tap()
            XCTAssertEqual(reminders.value as? String, "0")
            XCTAssertFalse(popular.isSelected)
            XCTAssertEqual(frequency.value as? String, "每日摘要")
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
                app.buttons["亮色"].firstMatch.tap()
                revealP1Preview(app)
                capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+page+"-light")
                for _ in 0..<6 where !app.buttons["暗色"].firstMatch.isHittable { app.swipeDown() }
                app.buttons["暗色"].firstMatch.tap()
                revealP1Preview(app)
                capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+page+"-dark")
                XCTAssertEqual(app.state,.runningForeground); app.terminate()
            }
        }
    }
    @MainActor func testTimeRangeDragAndPanInBothHosts() {
        for wrapper in [true, false] {
            let app = launch("slider", swiftUI: wrapper)
            XCTAssertTrue(app.buttons["暗色"].firstMatch.waitForExistence(timeout: 8))
            app.buttons[wrapper ? "暗色" : "亮色"].firstMatch.tap()
            let start = app.descendants(matching: .any).matching(identifier: "开始时间").firstMatch
            let end = app.descendants(matching: .any).matching(identifier: "结束时间").firstMatch
            for _ in 0..<4 where !start.isHittable { app.swipeUp() }
            XCTAssertTrue(start.isHittable && end.isHittable)
            XCTAssertEqual(start.value as? String, "08:30")
            XCTAssertEqual(end.value as? String, "17:45")
            let point = start.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            point.press(forDuration: 0.3, thenDragTo: point.withOffset(CGVector(dx: -28, dy: 0)))
            XCTAssertNotEqual(start.value as? String, "08:30")
            XCTAssertEqual(end.value as? String, "17:45")
            let oldStart = start.value as? String
            let middle = start.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .withOffset(CGVector(dx: (end.frame.midX - start.frame.midX) / 2, dy: 0))
            middle.press(forDuration: 0.3, thenDragTo: middle.withOffset(CGVector(dx: 24, dy: 0)))
            XCTAssertNotEqual(start.value as? String, oldStart)
            XCTAssertNotEqual(end.value as? String, "17:45")
            capture(app, wrapper ? "swiftui-time-range" : "uikit-time-range")
            app.terminate()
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
    @MainActor func testP1NumberAndDateFinalLightDarkBothHosts() {
        for wrapper in [true,false] {
            for page in ["numberInput","datePicker","dateRangePicker"] {
                let app = launch(page,swiftUI: wrapper)
                XCTAssertTrue(app.buttons["亮色"].firstMatch.waitForExistence(timeout: 10)); app.buttons["亮色"].firstMatch.tap(); revealP1Preview(app)
                capture(app,(wrapper ? "p1-final-swiftui-" : "p1-final-uikit-")+page+"-light")
                for _ in 0..<6 where !app.buttons["暗色"].firstMatch.isHittable { app.swipeDown() }
                app.buttons["暗色"].firstMatch.tap(); revealP1Preview(app)
                capture(app,(wrapper ? "p1-final-swiftui-" : "p1-final-uikit-")+page+"-dark")
                XCTAssertEqual(app.state,.runningForeground); app.terminate()
            }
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
    @MainActor func testMonthGridSelectionAndPagingInBothHosts() {
        for wrapper in [false, true] {
            let app = launch("monthGrid", swiftUI: wrapper)
            let title = app.staticTexts["month-grid-title"].firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 6))
            func center(_ id: String) -> XCUICoordinate {
                app.buttons["month-grid-\(id)"].firstMatch.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5))
            }
            let origin = title.frame.minY
            center("2026-12-17").press(forDuration: 0.05, thenDragTo: center("2026-12-3"))
            XCTAssertLessThan(title.frame.minY, origin, "A vertical drag inside the month must scroll its parent")
            revealP1Preview(app)
            let target = app.buttons["month-grid-2026-12-6"].firstMatch
            XCTAssertFalse(app.buttons["month-grid-2026-12-10"].firstMatch.isEnabled)
            target.tap()
            XCTAssertTrue(target.isSelected)
            center("2026-12-12").press(forDuration: 0.08, thenDragTo: center("2026-12-8"))
            waitForLabel(title, containing: "2027年1月")
            let january = app.buttons["month-grid-2027-1-6"].firstMatch
            XCTAssertTrue(january.waitForExistence(timeout: 5))
            XCTAssertFalse(january.isSelected)
            capture(app, wrapper ? "month-grid-swiftui" : "month-grid-uikit")
            center("2027-1-5").press(forDuration: 0.08, thenDragTo: center("2027-1-9"))
            waitForLabel(title, containing: "2026年12月")
            XCTAssertTrue(target.isSelected)
            waitForLabel(app.staticTexts["p1-events"], containing: "事件：3")
            app.terminate()
        }
    }

    @MainActor func testP1DateNativeDraftCancelConfirmInBothHosts() {
        for wrapper in [true,false] {
          for appearance in ["亮色","暗色"] {
            let app = launch("datePicker",swiftUI: wrapper),open = app.buttons["2026-12-03"].firstMatch
            XCTAssertTrue(app.buttons[appearance].firstMatch.waitForExistence(timeout: 10)); app.buttons[appearance].firstMatch.tap(); revealP1Preview(app)
            XCTAssertTrue(open.waitForExistence(timeout: 10)); if !open.isHittable { app.swipeUp() }; open.tap()
            let day = app.buttons["2026-12-07"].firstMatch; XCTAssertTrue(day.waitForExistence(timeout: 5)); day.tap()
            let cancel = app.buttons["取消日期"].firstMatch; XCTAssertTrue(cancel.isHittable); capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"date-draft-"+appearance)
            cancel.tap(); XCTAssertTrue(open.waitForExistence(timeout: 5)); XCTAssertTrue(open.isHittable)
            open.tap(); XCTAssertTrue(day.waitForExistence(timeout: 5)); day.tap(); app.buttons["确认日期"].firstMatch.tap()
            let committed = app.buttons["2026-12-07"].firstMatch; XCTAssertTrue(committed.waitForExistence(timeout: 5))
            waitForLabel(app.staticTexts["p1-events"],containing: "日期确认请求")
            capture(app,(wrapper ? "p1-swiftui-" : "p1-uikit-")+"date-confirmed"); app.terminate()
          }
        }
    }
    @MainActor func testP1SwiftUIExampleAnimationButtonsOperateAllFiveFamilies() {
        for page in ["mixedCheckbox","slider","valueProgress","datePicker","dateRangePicker"] {
            let app = launch(page,swiftUI: true)
            XCTAssertTrue(app.buttons["亮色"].firstMatch.waitForExistence(timeout: 10)); app.buttons["亮色"].firstMatch.tap(); revealP1Preview(app)
            for title in ["播放对应动画","快速反向","中途减弱动画"] {
                let action = app.buttons[title].firstMatch
                XCTAssertTrue(action.isHittable,"The animation action and target preview must be reachable together"); action.tap()
                if page == "datePicker" || page == "dateRangePicker" {
                    let cancel = app.buttons[page == "datePicker" ? "取消日期" : "取消区间"].firstMatch
                    if title == "快速反向" { let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"),object: cancel); XCTAssertEqual(XCTWaiter.wait(for: [closed],timeout: 5),.completed) }
                    else { XCTAssertTrue(cancel.waitForExistence(timeout: 5)); capture(app,"p1-demo-"+page+"-"+title); cancel.tap() }
                } else {
                    if title == "中途减弱动画" { XCTAssertTrue(app.buttons["减弱动画"].firstMatch.isSelected) }
                    capture(app,"p1-demo-"+page+"-"+title)
                }
            }
            XCTAssertEqual(app.state,.runningForeground); app.terminate()
        }
    }
    @MainActor func testP1ManualLeavesAndPairVisibleGeometryBothHostsAndAppearances() {
        for wrapper in [true,false] {
            for page in ["slider","valueProgress","countBadge","inputPair"] {
                for appearance in ["亮色","暗色"] {
                    let app = launch(page,swiftUI: wrapper)
                    XCTAssertTrue(app.buttons[appearance].firstMatch.waitForExistence(timeout: 10)); app.buttons[appearance].firstMatch.tap()
                    revealP1Preview(app)
                    func element(_ label: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: label).firstMatch }
                    func assertVisible(_ view: XCUIElement,minimumWidth: CGFloat,minimumHeight: CGFloat) {
                        XCTAssertTrue(view.waitForExistence(timeout: 5)); XCTAssertGreaterThanOrEqual(view.frame.width,minimumWidth); XCTAssertGreaterThanOrEqual(view.frame.height,minimumHeight)
                        XCTAssertGreaterThanOrEqual(view.frame.minY,app.frame.minY); XCTAssertLessThan(view.frame.maxY,app.frame.maxY-80,"Whole control must be visible above the host tabs")
                    }
                    switch page {
                    case "slider":
                        let slider = element("P1滑杆"); assertVisible(slider,minimumWidth: 200,minimumHeight: 44)
                        let caption = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@","0/3/6/9/10 网格")).firstMatch
                        XCTAssertTrue(caption.exists); XCTAssertGreaterThanOrEqual(caption.frame.minY,slider.frame.maxY)
                    case "valueProgress":
                        assertVisible(element("线形进度"),minimumWidth: 80,minimumHeight: 4)
                        assertVisible(element("圆形进度"),minimumWidth: 24,minimumHeight: 24)
                    case "countBadge":
                        assertVisible(element("120条示例更新"),minimumWidth: 18,minimumHeight: 18)
                        assertVisible(element("有示例更新"),minimumWidth: 8,minimumHeight: 8)
                    default:
                        let first = app.textFields["第一输入"],second = app.textFields["第二输入"]
                        // XCUI exposes the native editing row; each surrounding input has
                        // a 44pt container and 12pt horizontal insets (Apphost asserts it).
                        assertVisible(first,minimumWidth: 1,minimumHeight: 1); assertVisible(second,minimumWidth: 1,minimumHeight: 1)
                        XCTAssertEqual(first.frame.width+24,240,accuracy: 1); XCTAssertEqual(second.frame.width+24,96,accuracy: 1)
                        XCTAssertGreaterThan(second.frame.minY,first.frame.minY)
                        let caption = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@","240 + 8 + 96")).firstMatch
                        XCTAssertTrue(caption.exists); XCTAssertGreaterThanOrEqual(caption.frame.minY,second.frame.maxY)
                    }
                    capture(app,(wrapper ? "p1-leaf-swiftui-" : "p1-leaf-uikit-")+page+(appearance == "暗色" ? "-dark" : "-light")); app.terminate()
                }
            }
        }
    }
    @MainActor private func revealP1Preview(_ app: XCUIApplication) {
        let caption = app.staticTexts["p1-preview-caption"].firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: 5))
        let bottom = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY-8 : app.frame.maxY-24
        for _ in 0..<7 where caption.frame.maxY > bottom {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5,dy: 0.74)).press(forDuration: 0.05,thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5,dy: 0.61)))
        }
        let top = app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame.maxY : app.frame.minY
        XCTAssertGreaterThan(caption.frame.minY,top); XCTAssertLessThanOrEqual(caption.frame.maxY,bottom,"The actual preview caption must fit above the host tabs")
        let page = app.launchArguments.dropFirst().first ?? ""
        let target: XCUIElement
        switch page {
        case "radio": target = app.buttons["选项一"].firstMatch
        case "mixedCheckbox": target = app.buttons["三态选项"].firstMatch
        case "slider": target = app.descendants(matching: .any).matching(identifier: "P1滑杆").firstMatch
        case "numberInput": target = app.textFields["规范数字串"].firstMatch
        case "inputPair": target = app.textFields["第一输入"].firstMatch
        case "datePicker","dateRangePicker": target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@","2026-12-03")).firstMatch
        case "monthGrid": target = app.buttons["month-grid-2026-12-6"].firstMatch
        case "popup": target = app.buttons["打开弹出层"].firstMatch
        case "tooltip": target = app.buttons["查看控件说明"].firstMatch
        case "valueProgress": target = app.descendants(matching: .any).matching(identifier: "线形进度").firstMatch
        default: target = app.descendants(matching: .any).matching(identifier: "120条示例更新").firstMatch
        }
        XCTAssertTrue(target.exists); XCTAssertGreaterThan(target.frame.width,0); XCTAssertGreaterThan(target.frame.height,0)
        XCTAssertGreaterThanOrEqual(target.frame.minY,top); XCTAssertLessThanOrEqual(target.frame.maxY,caption.frame.minY,"Both the native preview and its caption must be visible")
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
