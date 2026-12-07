#if os(iOS)
import UIKit
import XCTest
import SXXWElementsUIKit

final class NavigationBarStyleTests: XCTestCase {
    @MainActor func testInlineDetailRetainsTheRootStyleAndNativeBarItems() {
        let bar = UINavigationBar()
        let root = UINavigationItem(title: "Library")
        let detail = UINavigationItem(title: "Collection")
        let action = UIBarButtonItem(barButtonSystemItem: .add, target: nil, action: nil)
        root.rightBarButtonItem = action
        bar.setItems([root, detail], animated: false)
        let backgroundColor = bar.standardAppearance.backgroundColor

        SXXWNavigationBarStyle.large.apply(to: root, in: bar)
        SXXWNavigationBarStyle.inline.apply(to: detail, in: bar)

        XCTAssertTrue(bar.prefersLargeTitles)
        XCTAssertEqual(root.largeTitleDisplayMode, .always)
        XCTAssertEqual(detail.largeTitleDisplayMode, .never)
        XCTAssertEqual(detail.title, "Collection")
        XCTAssertTrue(root.rightBarButtonItem === action)
        XCTAssertEqual(bar.standardAppearance.backgroundColor, backgroundColor)
    }
}
#endif
