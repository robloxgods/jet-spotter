import Foundation
import Observation

/// Which page is open. It is saved after every change, so the app can reopen there
/// if "Restart on last page" is on.
@MainActor @Observable
final class AppNavigation {
    static let restartKey = "restartOnLastPage"
    private static let pageKey = "lastPage"

    private struct SavedPage: Codable {
        let tab: AppTab
        let unlimited: [UnlimitedMode]
        let settings: [SettingsPage]
    }

    var tab = AppTab.home { didSet { save() } }
    var unlimitedPath: [UnlimitedMode] = [] { didSet { save() } }
    var settingsPath: [SettingsPage] = [] { didSet { save() } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        guard defaults.bool(forKey: Self.restartKey),
              let data = defaults.data(forKey: Self.pageKey),
              let page = try? JSONDecoder().decode(SavedPage.self, from: data)
        else { return }
        tab = page.tab
        unlimitedPath = page.unlimited.filter(\.isAvailable)
        settingsPath = page.settings
    }

    private func save() {
        let page = SavedPage(tab: tab, unlimited: unlimitedPath, settings: settingsPath)
        defaults.set(try? JSONEncoder().encode(page), forKey: Self.pageKey)
    }
}
