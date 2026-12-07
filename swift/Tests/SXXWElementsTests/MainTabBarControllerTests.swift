#if canImport(UIKit)
import XCTest
import UIKit
@testable import SXXWElementsUIKit

final class MainTabBarControllerTests: XCTestCase {
    private typealias Destination = (tab: SXXWMainTab<String>, page: UIViewController)

    @MainActor func testNativeTabBarUsesTheSuppliedPagesAndItems() throws {
        let home = UIViewController()
        let inbox = UIViewController()
        let image = try XCTUnwrap(UIImage(systemName: "tray"))
        let selectedImage = try XCTUnwrap(UIImage(systemName: "tray.fill"))
        let tabs: [Destination] = [
            (.init(id: "home", title: "Home"), home),
            (.init(id: "inbox", title: "Inbox", image: image, selectedImage: selectedImage,
                   accessibilityIdentifier: "main.inbox"), inbox),
        ]
        let controller = try SXXWMainTabBarController(tabs: tabs, selectedID: "inbox")
        controller.loadViewIfNeeded()

        XCTAssertEqual(controller.viewControllers?.map(ObjectIdentifier.init), [ObjectIdentifier(home), ObjectIdentifier(inbox)])
        XCTAssertEqual(controller.selectedID, "inbox")
        XCTAssertTrue(controller.selectedViewController === inbox)
        let items = try XCTUnwrap(controller.tabBar.items)
        XCTAssertEqual(items.compactMap(\.title), ["Home", "Inbox"])
        let item = try XCTUnwrap(items.last)
        XCTAssertTrue(item === inbox.tabBarItem)
        XCTAssertEqual(item.image, image)
        XCTAssertEqual(item.selectedImage, selectedImage)
        XCTAssertEqual(item.accessibilityIdentifier, "main.inbox")
    }

    @MainActor func testUpdatingMountedTabKeepsNativeItemState() throws {
        let home = UIViewController()
        let inbox = UIViewController()
        let homeTab: Destination = (.init(id: "home", title: "Home"), home)
        let inboxTab: Destination = (.init(id: "inbox", title: "Inbox"), inbox)
        let controller = try SXXWMainTabBarController(tabs: [homeTab, inboxTab], selectedID: "home")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true; window.rootViewController = nil }

        let item = try XCTUnwrap(controller.tabBar.items?.last)
        item.badgeValue = "4"
        item.isEnabled = false
        let image = try XCTUnwrap(UIImage(systemName: "tray"))
        let selectedImage = try XCTUnwrap(UIImage(systemName: "tray.fill"))
        let renamed: Destination = (.init(id: "inbox", title: "Messages", image: image, selectedImage: selectedImage,
                                           accessibilityIdentifier: "main.messages"), inbox)
        try controller.setTabs([homeTab, renamed], selectedID: "home")
        controller.view.layoutIfNeeded()

        let current = try XCTUnwrap(controller.tabBar.items?.last)
        XCTAssertTrue(current === item)
        XCTAssertTrue(current === inbox.tabBarItem)
        XCTAssertEqual(current.title, "Messages")
        XCTAssertEqual(current.image, image)
        XCTAssertEqual(current.selectedImage, selectedImage)
        XCTAssertEqual(current.accessibilityIdentifier, "main.messages")
        XCTAssertEqual(current.badgeValue, "4")
        XCTAssertFalse(current.isEnabled)
        XCTAssertTrue(controller.selectedViewController === home)
    }

    @MainActor func testReorderingAndRemovingTabsKeepsTheSelectedPageAndItsNavigationStack() throws {
        let root = UIViewController()
        let detail = UIViewController()
        let library = UINavigationController(rootViewController: root)
        library.pushViewController(detail, animated: false)
        let home = UIViewController()
        let settings = UIViewController()
        let homeTab: Destination = (.init(id: "home", title: "Home"), home)
        let libraryTab: Destination = (.init(id: "library", title: "Library"), library)
        let settingsTab: Destination = (.init(id: "settings", title: "Settings"), settings)
        let controller = try SXXWMainTabBarController(tabs: [homeTab, libraryTab, settingsTab], selectedID: "library")
        controller.onSelectionRequested = { id in
            XCTFail("Programmatic tab updates must not request selection of \(id)")
            return false
        }

        try controller.setTabs([settingsTab, homeTab, libraryTab], selectedID: "library")
        XCTAssertEqual(controller.selectedIndex, 2)
        XCTAssertTrue(controller.selectedViewController === library)
        XCTAssertTrue(library.topViewController === detail)

        let renamedLibrary: Destination = (.init(id: "library", title: "My Library"), library)
        try controller.setTabs([renamedLibrary, settingsTab], selectedID: "library")
        XCTAssertEqual(controller.viewControllers?.count, 2)
        XCTAssertEqual(controller.selectedIndex, 0)
        XCTAssertEqual(controller.selectedID, "library")
        XCTAssertTrue(controller.selectedViewController === library)
        XCTAssertEqual(library.tabBarItem.title, "My Library")
        XCTAssertTrue(library.topViewController === detail)
    }

    @MainActor func testInvalidTabUpdatesLeavePagesAndSelectionUnchanged() throws {
        let home = UIViewController()
        let homeTab: Destination = (.init(id: "home", title: "Home"), home)
        let controller = try SXXWMainTabBarController(tabs: [homeTab], selectedID: "home")
        let destinations: [Destination] = (1...5).map { index in
            (.init(id: "tab-\(index)", title: "Tab \(index)"), UIViewController())
        }
        let parent = UIViewController()
        let contained = UIViewController()
        parent.addChild(contained)
        contained.didMove(toParent: parent)

        let invalidInputs: [(tabs: [Destination], error: SXXWMainTabError)] = [
            ([], .invalidTabCount(0)),
            ([homeTab] + destinations, .invalidTabCount(6)),
            ([homeTab, (.init(id: "other", title: " "), UIViewController())], .emptyTitle),
            ([homeTab, (.init(id: "home", title: "Duplicate"), UIViewController())], .duplicateID),
            ([homeTab, (.init(id: "other", title: "Same Page"), home)], .duplicatePage),
            ([homeTab, (.init(id: "other", title: "Contained"), contained)], .pageAlreadyContained),
            ([(.init(id: "other", title: "Other"), UIViewController())], .missingSelection),
        ]
        for (tabs, expectedError) in invalidInputs {
            XCTAssertThrowsError(try controller.setTabs(tabs, selectedID: "home")) { error in
                XCTAssertEqual(error as? SXXWMainTabError, expectedError)
            }
            XCTAssertEqual(controller.viewControllers?.count, 1)
            XCTAssertTrue(controller.selectedViewController === home)
            XCTAssertEqual(controller.selectedID, "home")
            XCTAssertEqual(home.tabBarItem.title, "Home")
        }

        try controller.setTabs(destinations, selectedID: "tab-5")
        XCTAssertEqual(controller.viewControllers?.count, 5)
        XCTAssertTrue(controller.selectedViewController === destinations[4].page)
    }

    @MainActor func testAncestorAsDestinationThrowsWithoutChangingContainment() throws {
        let home = UIViewController()
        let homeTab: Destination = (.init(id: "home", title: "Home"), home)
        let controller = try SXXWMainTabBarController(tabs: [homeTab], selectedID: "home")
        let root = UIViewController()
        let parent = UIViewController()
        root.addChild(parent)
        parent.didMove(toParent: root)
        parent.addChild(controller)
        controller.didMove(toParent: parent)

        let renamed: Destination = (.init(id: "home", title: "Renamed"), home)
        let ancestor: Destination = (.init(id: "root", title: "Root"), root)
        XCTAssertThrowsError(try controller.setTabs([renamed, ancestor], selectedID: "root")) { error in
            XCTAssertEqual(error as? SXXWMainTabError, .pageAlreadyContained)
        }
        XCTAssertNil(root.parent)
        XCTAssertTrue(parent.parent === root)
        XCTAssertTrue(controller.parent === parent)
        XCTAssertEqual(controller.viewControllers?.count, 1)
        XCTAssertEqual(controller.selectedID, "home")
        XCTAssertTrue(controller.selectedViewController === home)
        XCTAssertEqual(home.tabBarItem.title, "Home")
    }

    @MainActor func testNativeDelegateRequestsSelectionAndReselectionWhileProgrammaticSelectionIsSilent() throws {
        let home = UIViewController()
        let inbox = UIViewController()
        let controller = try SXXWMainTabBarController(tabs: [
            (.init(id: "home", title: "Home"), home),
            (.init(id: "inbox", title: "Inbox"), inbox),
        ], selectedID: "home")
        let delegate = try XCTUnwrap(controller.delegate)
        var requests: [String] = []
        var acceptsSelection = false
        controller.onSelectionRequested = { id in
            requests.append(id)
            return acceptsSelection
        }

        XCTAssertTrue(controller.select("inbox"))
        XCTAssertFalse(controller.select("missing"))
        XCTAssertTrue(controller.selectedViewController === inbox)
        XCTAssertTrue(requests.isEmpty)

        XCTAssertEqual(delegate.tabBarController?(controller, shouldSelect: home), false)
        XCTAssertEqual(requests, ["home"])
        XCTAssertEqual(controller.selectedID, "inbox")
        XCTAssertTrue(controller.selectedViewController === inbox)

        acceptsSelection = true
        // UIKit selects the destination after the delegate accepts the request.
        XCTAssertEqual(delegate.tabBarController?(controller, shouldSelect: home), true)
        controller.selectedViewController = home
        delegate.tabBarController?(controller, didSelect: home)
        XCTAssertEqual(requests, ["home", "home"])
        XCTAssertEqual(controller.selectedID, "home")

        XCTAssertEqual(delegate.tabBarController?(controller, shouldSelect: home), true)
        delegate.tabBarController?(controller, didSelect: home)
        XCTAssertEqual(requests, ["home", "home", "home"])
        XCTAssertTrue(controller.selectedViewController === home)
    }

    @MainActor func testDelegateRejectsARequestedPageRemovedDuringTheCallback() throws {
        let home = UIViewController()
        let inbox = UIViewController()
        let homeTab: Destination = (.init(id: "home", title: "Home"), home)
        let inboxTab: Destination = (.init(id: "inbox", title: "Inbox"), inbox)
        let controller = try SXXWMainTabBarController(tabs: [homeTab, inboxTab], selectedID: "home")
        let delegate = try XCTUnwrap(controller.delegate)
        controller.onSelectionRequested = { [weak controller] id in
            XCTAssertEqual(id, "inbox")
            do {
                try controller?.setTabs([homeTab], selectedID: "home")
            } catch {
                XCTFail("Removing the requested page failed: \(error)")
            }
            return true
        }

        XCTAssertEqual(delegate.tabBarController?(controller, shouldSelect: inbox), false)
        XCTAssertEqual(controller.viewControllers?.count, 1)
        XCTAssertTrue(controller.selectedViewController === home)
    }
}
#endif
