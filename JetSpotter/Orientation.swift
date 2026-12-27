import UIKit
import UserNotifications

/// iPhones stay in portrait unless "Unlock Landscape mode" is on. iPads can always rotate.
enum Orientation {
    static let storageKey = "unlocksLandscape"

    static var allowed: UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .pad { return .all }
        return UserDefaults.standard.bool(forKey: storageKey) ? .allButUpsideDown : .portrait
    }

    /// Call this after the option changes. Turning it off in landscape rotates back to portrait.
    static func update() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            }
            if allowed == .portrait {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
            }
        }
    }
}

/// Turns the whole app around for languages that are read from right to left. By itself, iOS would
/// only look at the language of the device.
enum ReadingDirection {
    static func update() {
        let isRightToLeft = Localizer.shared.language.isRightToLeft
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                window.traitOverrides.layoutDirection = isRightToLeft ? .rightToLeft : .leftToRight
                window.updateTraitsIfNeeded()
            }
        }
    }
}

#if targetEnvironment(macCatalyst)
/// The Mac asks this one what is in the menu bar.
typealias AppDelegateParent = UIResponder
#else
typealias AppDelegateParent = NSObject
#endif

final class AppDelegate: AppDelegateParent, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // This early, so a tap on a notification that opened the app counts too.
        UNUserNotificationCenter.current().delegate = self
        #if targetEnvironment(macCatalyst)
        AppIcon.saved.showInDock()
        #endif
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    /// This wins over the orientations in the build settings, where iPhone only has portrait.
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        Orientation.allowed
    }

    #if targetEnvironment(macCatalyst)
    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        MacVersion.removeUnusedMenus(from: builder)
    }
    #endif
}
