import SwiftUI

/// Opens pages for the widgets, and for the buttons that show up when holding the app icon.
///
/// The buttons are in Info.plist, so they are there before the app was ever opened.
/// Their types are the names of the tabs. Every window has its own delegate, and SwiftUI
/// puts it in the environment of that window.
@Observable
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    private(set) var requestedPlace: AppPlace?
    @ObservationIgnored private weak var scene: UIWindowScene?

    /// The app was closed when the button or widget was pressed.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        self.scene = scene as? UIWindowScene
        #if targetEnvironment(macCatalyst)
        self.scene.map(MacVersion.setUp)
        #endif
        requestedPlace = options.shortcutItem.flatMap(place) ?? options.urlContexts.first.flatMap { AppPlace(link: $0.url) }
    }

    /// The app was still open in the background.
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        closePopups()
        requestedPlace = place(for: shortcutItem)
        completionHandler(requestedPlace != nil)
    }

    func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) {
        guard let place = contexts.first.flatMap({ AppPlace(link: $0.url) }) else { return }
        closePopups()
        requestedPlace = place
    }

    /// A popup or menu that was left open would cover the page.
    func closePopups() {
        for window in scene?.windows ?? [] {
            window.rootViewController?.dismiss(animated: false)
        }
    }

    /// Returns the page only once, so it doesn't open again later.
    func takeRequest() -> AppPlace? {
        defer { requestedPlace = nil }
        return requestedPlace
    }

    private func place(for shortcutItem: UIApplicationShortcutItem) -> AppPlace? {
        AppPlace(rawValue: shortcutItem.type.lowercased())
    }
}
