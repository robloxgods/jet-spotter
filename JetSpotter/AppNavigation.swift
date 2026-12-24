import Foundation
import Observation

/// A page that opens from one of the tabs.
///
/// All tabs share this one type. On iPad, picking another tab swaps the page beside the
/// sidebar, and SwiftUI crashes if the new page's path has a different type than the old one.
/// That includes tabs without a path, so every tab's `NavigationStack` needs one.
enum AppPage: Hashable {
    case daily(DailyChallenge)
    case unlimited(UnlimitedMode)
    case settings(SettingsPage)
}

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
    var dailyPath: [AppPage] = [] { didSet { save() } }
    var unlimitedPath: [AppPage] = [] { didSet { save() } }
    var settingsPath: [AppPage] = [] { didSet { save() } }

    /// Changes whenever another page opens or closes.
    var openPage: [AnyHashable] { [tab, dailyPath, unlimitedPath, settingsPath] }

    /// The part of the Unlimited page to scroll to when it opens.
    var unlimitedTarget: UnlimitedCategory?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        guard defaults.bool(forKey: Self.restartKey),
              let data = defaults.data(forKey: Self.pageKey),
              let page = try? JSONDecoder().decode(SavedPage.self, from: data)
        else { return }
        tab = page.tab
        unlimitedPath = page.unlimited.map(AppPage.unlimited)
        settingsPath = page.settings.map(AppPage.settings)
        // An older challenge is over, so that opens the Daily page instead.
        dailyPath = (page.daily ?? []).filter { $0.day == DailyChallenge.today }.map(AppPage.daily)
    }

    /// Opens the first page of a tab, even if something else was still open there.
    func open(_ tab: AppTab) {
        switch tab {
        case .daily: dailyPath = []
        case .unlimited: unlimitedPath = []
        case .settings: settingsPath = []
        case .home, .airports: break
        }
        self.tab = tab
    }

    func openUnlimited(at category: UnlimitedCategory) {
        unlimitedTarget = category
        open(.unlimited)
    }

    func openTutorial() {
        settingsPath = [.settings(.tutorial)]
        tab = .settings
    }

    private func save() {
        let page = SavedPage(
            tab: tab,
            unlimited: unlimitedPath.compactMap { if case .unlimited(let mode) = $0 { mode } else { nil } },
            settings: settingsPath.compactMap { if case .settings(let page) = $0 { page } else { nil } },
            daily: dailyPath.compactMap { if case .daily(let challenge) = $0 { challenge } else { nil } }
        )
        defaults.set(try? JSONEncoder().encode(page), forKey: Self.pageKey)
    }
}
