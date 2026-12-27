import UIKit
import SXXWThemeUIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "Theme", sessionRole: connectingSceneSession.role)
    }
}

@MainActor
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var theme: SXXWUIKitTheme?
    private var appearanceObservation: SXXWThemeObservation?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let storage = CatalogPreferenceStorage(key: "sxxw.theme.catalog.\(session.persistentIdentifier)")
        let theme = SXXWUIKitTheme(configuration: CatalogTypography.configuration(), storage: storage)
        self.theme = theme
        let window = UIWindow(windowScene: scene)
        window.sxxwTheme = theme
        window.rootViewController = UINavigationController(rootViewController: ThemeSampleController())
        window.overrideUserInterfaceStyle = theme.preferredUserInterfaceStyle
        appearanceObservation = try? theme.controller.observe(deliverCurrent: false) { [weak window, weak theme] _ in
            guard let theme else { return }
            // The scene host owns outer chrome and SwiftUI safe areas, too.
            window?.overrideUserInterfaceStyle = theme.preferredUserInterfaceStyle
        }
        self.window = window
        window.makeKeyAndVisible()
        CatalogTypography.logSelection(for: theme, traits: window.traitCollection)
        Task {
            try? await theme.controller.restore()
            CatalogTypography.logSelection(for: theme, traits: window.traitCollection)
        }
        for context in connectionOptions.urlContexts { applyURL(context.url) }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        for context in URLContexts { applyURL(context.url) }
    }

    private func applyURL(_ url: URL) {
        guard let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "mode" })?.value,
              let mode = SXXWThemeMode(rawValue: value) else { return }
        try? theme?.controller.setMode(mode)
    }
}
