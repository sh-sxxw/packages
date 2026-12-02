import XCTest

final class ElementsNativeInputUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testNativeElementsInputAndPresentation() {
        let app = XCUIApplication(bundleIdentifier: "dev.sxxw.sxxwThemeCatalog")
        app.launch()
        openComponent("Input 输入", in: app)
        let input = app.textFields.matching(NSPredicate(format: "label BEGINSWITH %@", "通用输入")).firstMatch
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        input.tap()
        input.typeText("中文控件保留123")
        XCTAssertEqual(input.value as? String, "中文控件保留123")
        let toggle = app.buttons["切换预览明暗"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.tap()
        XCTAssertEqual(input.value as? String, "中文控件保留123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        attach(app, "elements-native-input-chinese")
        toggle.tap()
        XCTAssertEqual(input.value as? String, "中文控件保留123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        app.buttons["返回组件目录"].tap()

        openComponent("SecureInput 安全文本", in: app)
        let secure = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "安全文本")).firstMatch
        XCTAssertTrue(secure.waitForExistence(timeout: 5))
        secure.tap()
        secure.typeText("secure123")
        XCTAssertNotEqual(secure.value as? String, "secure123")
        app.buttons["显示安全文本"].tap()
        let revealed = app.textFields.matching(NSPredicate(format: "label BEGINSWITH %@", "安全文本")).firstMatch
        XCTAssertEqual(revealed.value as? String, "secure123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        app.buttons["返回组件目录"].tap()

        openComponent("SecureInput 安全文本", in: app)
        app.buttons["显示安全文本"].tap()
        let visible = app.textFields.matching(NSPredicate(format: "label == %@", "安全文本")).firstMatch
        visible.tap()
        visible.typeText("安全中文123")
        XCTAssertEqual(visible.value as? String, "安全中文123")
        app.buttons["隐藏安全文本"].tap()
        XCTAssertNotEqual(secure.value as? String, "安全中文123")
        app.buttons["显示安全文本"].tap()
        XCTAssertEqual(visible.value as? String, "安全中文123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        attach(app, "elements-native-secure-chinese-revealed")
        app.buttons["返回组件目录"].tap()

        openComponent("Button 按钮", in: app)
        let primary = app.buttons["主要操作"]
        XCTAssertTrue(primary.waitForExistence(timeout: 5))
        if !primary.isHittable { app.swipeUp() }
        primary.tap()
        let counter = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "操作次数：1")).firstMatch
        if !counter.exists { app.swipeDown() }
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        attach(app, "elements-native-buttons")
        app.buttons["返回组件目录"].tap()

        openComponent("Dialog 对话框", in: app)
        let trigger = app.buttons["打开确认对话框"]
        XCTAssertTrue(trigger.waitForExistence(timeout: 5))
        if !trigger.isHittable { app.swipeUp() }
        trigger.tap()
        XCTAssertTrue(app.buttons["取消"].waitForExistence(timeout: 5))
        app.buttons["取消"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "已取消")).firstMatch.waitForExistence(timeout: 5))
        trigger.tap()
        XCTAssertTrue(app.buttons["确认"].waitForExistence(timeout: 5))
        attach(app, "elements-native-dialog")
        app.buttons["确认"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "已确认")).firstMatch.waitForExistence(timeout: 5))
        attach(app, "elements-native-dialog-confirmed")
    }

    @MainActor
    private func openComponent(_ title: String, in app: XCUIApplication) {
        let target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        for _ in 0..<12 {
            if target.exists && target.isHittable {
                target.tap()
                if app.buttons["返回组件目录"].waitForExistence(timeout: 2) { return }
                // A tap while the native list is decelerating can stop scrolling.
                // Retry only after observing that the component page did not open.
                if target.exists && target.isHittable {
                    target.tap()
                    if app.buttons["返回组件目录"].waitForExistence(timeout: 2) { return }
                }
            }
            app.swipeUp()
        }
        XCTFail("Catalog entry not reachable: \(title)")
    }

    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
