import Foundation

extension Bundle {
    /// Where the photos and lists are. The widgets are inside the app and use the app's,
    /// so there is only one copy of everything.
    static let app: Bundle = {
        let main = Bundle.main
        guard main.bundleURL.pathExtension == "appex" else { return main }
        let app = main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        return Bundle(url: app) ?? main
    }()
}
