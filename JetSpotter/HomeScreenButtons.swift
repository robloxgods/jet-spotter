import SwiftUI

/// Opens the tab for the buttons that show up when holding the app icon.
///
/// The buttons are in Info.plist, so they are there before the app was ever opened.
/// Their types are the names of the tabs. Every window has its own delegate, and SwiftUI
/// puts it in the environment of that window.
@Observable
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    private(set) var requestedTab: AppTab?

    /// The app was closed when the button was pressed.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        requestedTab = options.shortcutItem.flatMap { AppTab(rawValue: $0.type) }
    }

    /// The app was still open in the background.
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        // A popup or menu that was left open would cover the tab.
        for window in windowScene.windows {
            window.rootViewController?.dismiss(animated: false)
        }
        requestedTab = AppTab(rawValue: shortcutItem.type)
        completionHandler(requestedTab != nil)
    }

    /// Returns the tab only once, so it doesn't open again later.
    func takeRequest() -> AppTab? {
        defer { requestedTab = nil }
        return requestedTab
    }
}
