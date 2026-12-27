import UIKit
import SwiftUI
import SXXWElementsUIKit

@UIApplicationMain
final class ElementsAppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "Elements", sessionRole: session.role)
    }
}

@MainActor
final class ElementsSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var observation: SXXWThemeObservation?
    private func applyTabTypography(_ tabs: UITabBarController,theme: SXXWUIKitTheme) {
        let resolved = theme.resolve(for: tabs.traitCollection), font = theme.resolve(for: tabs.traitCollection).font(.labelMedium)
        let appearance = UITabBarAppearance(); appearance.configureWithDefaultBackground()
        for layout in [appearance.stackedLayoutAppearance,appearance.inlineLayoutAppearance,appearance.compactInlineLayoutAppearance] {
            layout.normal.titleTextAttributes = [.font: font,.foregroundColor: resolved.color(.contentSecondary)]
            layout.selected.titleTextAttributes = [.font: font,.foregroundColor: resolved.color(.brandDefault)]
            layout.disabled.titleTextAttributes = [.font: font,.foregroundColor: resolved.color(.contentDisabled)]
            layout.focused.titleTextAttributes = [.font: font,.foregroundColor: resolved.color(.contentPrimary)]
        }
        tabs.tabBar.standardAppearance = appearance
        if #available(iOS 15.0, *) { tabs.tabBar.scrollEdgeAppearance = appearance }
        for item in tabs.tabBar.items ?? [] {
            item.setTitleTextAttributes([.font: font],for: .normal)
            item.setTitleTextAttributes([.font: font],for: .selected)
        }
    }
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let theme = SXXWUIKitTheme(configuration: CatalogTypography.configuration(.init(mode: .light)))
        let window = UIWindow(windowScene: scene)
        window.sxxwTheme = theme
        let uiKit = CatalogDirectoryController(usesSwiftUI: false)
        uiKit.tabBarItem = UITabBarItem(title: "UIKit 原生", image: UIImage(systemName: "square.grid.2x2"), tag: 0)
        let swiftUI = CatalogDirectoryController(usesSwiftUI: true)
        swiftUI.tabBarItem = UITabBarItem(title: "SwiftUI 封装", image: UIImage(systemName: "square.on.square"), tag: 1)
        let tabs = UITabBarController(); tabs.viewControllers = [UINavigationController(rootViewController: uiKit), UINavigationController(rootViewController: swiftUI)]
        applyTabTypography(tabs,theme: theme)
        window.rootViewController = tabs
        window.overrideUserInterfaceStyle = theme.preferredUserInterfaceStyle
        observation = try? theme.controller.observe(deliverCurrent: false) { [weak window, weak theme, weak tabs, weak self] _ in
            if let theme {
                window?.overrideUserInterfaceStyle = theme.preferredUserInterfaceStyle
                if let tabs { self?.applyTabTypography(tabs,theme: theme) }
            }
        }
        self.window = window; window.makeKeyAndVisible()
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "--page"), arguments.count > index + 1,
           let section = CatalogSection(rawValue: arguments[index + 1]) {
            let useWrapper = arguments.contains("--swiftui")
            tabs.selectedIndex = useWrapper ? 1 : 0
            // A launch shortcut can push before the selected tab has joined the window.
            (useWrapper ? swiftUI : uiKit).open(section, launchTheme: theme)
        }
    }
}
