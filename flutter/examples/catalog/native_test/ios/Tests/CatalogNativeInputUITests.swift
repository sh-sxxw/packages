import XCTest
import UIKit

final class CatalogNativeInputUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testNativeKeyboardInputSurvivesThemeChanges() {
        let app = XCUIApplication(bundleIdentifier: "dev.sxxw.sxxwThemeCatalog")
        app.launch()
        let input = app.textFields.element(boundBy: 0)
        XCTAssertTrue(input.waitForExistence(timeout: 15))
        input.tap()
        input.typeText("中文主题保留123")
        XCTAssertEqual(input.value as? String, "中文主题保留123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        for (label, name) in [("亮色", "light"), ("黑色", "dark"), ("系统", "system")] {
            let mode = app.buttons[label].firstMatch
            XCTAssertTrue(mode.waitForExistence(timeout: 5))
            mode.tap()
            XCTAssertEqual(input.value as? String, "中文主题保留123")
            XCTAssertTrue(app.keyboards.firstMatch.exists, "Native keyboard focus lost after \(label)")
            waitForBackground(app, expected: name == "light" ? [244, 245, 248] : [8, 8, 11])
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "native-keyboard-" + name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        print("SXXW_NATIVE_SYSTEM_READY")
        fflush(stdout)
        waitForBackground(app, expected: [244, 245, 248], timeout: 20)
        XCTAssertEqual(input.value as? String, "中文主题保留123")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        XCTAssertTrue(app.buttons["系统"].firstMatch.isSelected)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "native-keyboard-system-os-light"
        attachment.lifetime = .keepAlways
        add(attachment)
        let done = app.keyboards.buttons["Done"].firstMatch
        if done.exists { done.tap() }
        XCTAssertEqual(input.value as? String, "中文主题保留123")
        let clean = XCTAttachment(screenshot: app.screenshot())
        clean.name = "native-keyboard-system-light-clean"
        clean.lifetime = .keepAlways
        add(clean)
    }

    @MainActor
    private func waitForBackground(_ app: XCUIApplication, expected: [Int], timeout: TimeInterval = 5) {
        let deadline = Date().addingTimeInterval(timeout)
        var actual: [Int] = []
        repeat {
            actual = backgroundPixel(app)
            if zip(actual, expected).allSatisfy({ abs($0 - $1) <= 1 }) { return }
            Thread.sleep(forTimeInterval: 0.2)
        } while Date() < deadline
        XCTFail("Native rendered background \(actual) does not match \(expected)")
    }

    @MainActor
    private func backgroundPixel(_ app: XCUIApplication) -> [Int] {
        let image = app.screenshot().image.cgImage!
        var pixel: [UInt8] = [0, 0, 0, 0]
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        pixel.withUnsafeMutableBytes { buffer in
            let context = CGContext(data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                    bytesPerRow: 4, space: colorSpace,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
            context.draw(image, in: CGRect(x: -6, y: -image.height / 2, width: image.width, height: image.height))
        }
        return pixel.prefix(3).map(Int.init)
    }
}
