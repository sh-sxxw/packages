import XCTest

final class ThemeCatalogUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testNativeModeSwitchRetainsInputAndUpdatesAppearance() {
        let app = XCUIApplication()
        app.launch()
        let input = app.textFields["theme.input"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertEqual(input.placeholderValue, "在这里输入，切换主题后仍会保留")
        attachScreenshot(app, name: "native-chinese-placeholder")
        input.tap()
        input.typeText("kept value\n")
        app.segmentedControls["theme.mode"].buttons["暗色"].tap()
        XCTAssertEqual(input.value as? String, "kept value")
        XCTAssertEqual(app.staticTexts["theme.currentMode"].label, "当前：暗色")
        attachScreenshot(app, name: "native-dark-input-preserved")
        app.segmentedControls["theme.mode"].buttons["亮色"].tap()
        XCTAssertEqual(app.staticTexts["theme.currentMode"].label, "当前：亮色")
        XCTAssertEqual(input.value as? String, "kept value")
        attachScreenshot(app, name: "native-light-input-preserved")
        app.buttons["theme.reset"].tap()
        XCTAssertTrue(app.segmentedControls["theme.mode"].buttons["系统"].isSelected)
        XCTAssertEqual(input.value as? String, "kept value")
        attachScreenshot(app, name: "native-reset-input-preserved")
    }

    @MainActor
    func testSwiftUIWrapperSharesThemeWithNativePage() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["catalog.openSwiftUI"].tap()
        let modes = app.segmentedControls["theme.mode"]
        XCTAssertTrue(modes.waitForExistence(timeout: 10))
        let input = app.textFields["theme.input"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        attachScreenshot(app, name: "swiftui-chinese-placeholder")
        input.tap()
        input.typeText("wrapped input\n")
        modes.buttons["暗色"].tap()
        XCTAssertEqual(app.staticTexts["theme.currentMode"].label, "当前：暗色")
        XCTAssertEqual(input.value as? String, "wrapped input")
        attachScreenshot(app, name: "swiftui-wrapper-dark-input-preserved")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(app.staticTexts["theme.currentMode"].label, "当前：暗色")
        XCTAssertTrue(app.segmentedControls["theme.mode"].buttons["暗色"].isSelected)
    }

    @MainActor
    private func attachScreenshot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
