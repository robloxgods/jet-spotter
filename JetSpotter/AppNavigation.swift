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
        /// Missing in saves from before the daily challenge.
        let daily: [DailyChallenge]?
    }

    var tab = AppTab.home { didSet { save() } }
    var dailyPath: [DailyChallenge] = [] { didSet { save() } }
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
        // An older challenge is over, so that opens the Daily page instead.
        dailyPath = (page.daily ?? []).filter { $0 == .today }
    }

    private func save() {
        let page = SavedPage(tab: tab, unlimited: unlimitedPath, settings: settingsPath, daily: dailyPath)
        defaults.set(try? JSONEncoder().encode(page), forKey: Self.pageKey)
    }
}
