import Foundation

extension Bundle {
    /// Where the photos and lists are. The widgets are inside the app and use the app's,
    /// so there is only one copy of everything.
    static let app: Bundle = {
        let main = Bundle.main
        guard isWidgets else { return main }
        let app = main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        return Bundle(url: app) ?? main
    }()

    /// Whether this code runs in the widgets instead of the app.
    static let isWidgets = Bundle.main.bundleURL.pathExtension == "appex"
}
