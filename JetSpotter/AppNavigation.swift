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
    case airport(AirportMode)
    case impostor(ImpostorMode)
    case quiz(QuizMode)
    case soundboard
    case todayInAviation
    case settings(SettingsPage)
}

/// Which page is open. It is saved after every change, so the app can reopen there
/// if "Restart on last page" is on.
@MainActor @Observable
final class AppNavigation {
    static let restartKey = "restartOnLastPage"
    static let placeKey = "lastPlace"
    private static let pageKey = "lastPage"

    private struct SavedPage: Codable {
        let tab: AppTab
        let unlimited: [UnlimitedMode]
        let settings: [SettingsPage]
        /// Missing in saves from before the daily challenge.
        let daily: [DailyChallenge]?
        /// Missing in saves from before the airport modes could be opened.
        let airports: [AirportMode]?
        /// Missing in saves from before Impostor Spot.
        let impostor: [ImpostorMode]?
        /// Missing in saves from before the Quizzes.
        let quiz: [QuizMode]?
        /// Missing in saves from before the Soundboard.
        let soundboard: Bool?
        /// Missing in saves from before Today in Aviation.
        let todayInAviation: Bool?
    }

    var tab = AppTab.home { didSet { save() } }
    var dailyPath: [AppPage] = [] { didSet { save() } }
    var unlimitedPath: [AppPage] = [] { didSet { save() } }
    var minigamesPath: [AppPage] = [] { didSet { save() } }
    var settingsPath: [AppPage] = [] { didSet { save() } }

    /// Changes whenever another page opens or closes.
    var openPage: [AnyHashable] { [tab, dailyPath, unlimitedPath, minigamesPath, settingsPath] }

    /// The part of the Unlimited page to scroll to when it opens.
    var unlimitedTarget: UnlimitedCategory?
    /// The same for the Minigames page.
    var minigamesTarget: Minigame?
    /// The challenge a widget asked for. The Daily page opens it, after checking the connection.
    var requestedChallenge: DailyChallenge.Kind?
    /// The photo that is open over everything else.
    var fullScreenPhoto: ZoomablePhoto?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        guard defaults.bool(forKey: Self.restartKey),
              let data = defaults.data(forKey: Self.pageKey),
              let page = try? JSONDecoder().decode(SavedPage.self, from: data)
        else { return }
        tab = page.tab
        unlimitedPath = page.unlimited.map(AppPage.unlimited)
        minigamesPath = (page.airports ?? []).map(AppPage.airport) + (page.impostor ?? []).map(AppPage.impostor)
            + (page.quiz ?? []).map(AppPage.quiz) + (page.soundboard == true ? [.soundboard] : [])
            + (page.todayInAviation == true ? [.todayInAviation] : [])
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
        case .minigames: minigamesPath = []
        case .home: break
        }
        self.tab = tab
    }

    /// Opens a page for a widget or a Home Screen button.
    func go(to place: AppPlace) {
        switch place.page {
        case .airport, .impostor, .quiz, .soundboard, .todayInAviation: minigamesPath = [place.page].compactMap(\.self)
        case .unlimited: unlimitedPath = [place.page].compactMap(\.self)
        case .daily(let challenge):
            open(.daily)
            requestedChallenge = challenge.kind
        case .settings, nil: open(place.tab)
        }
        tab = place.tab
    }

    func openUnlimited(at category: UnlimitedCategory) {
        unlimitedTarget = category
        open(.unlimited)
    }

    func openMinigames(at game: Minigame) {
        minigamesTarget = game
        open(.minigames)
    }

    /// Closes everything that is open in any tab first.
    func reset(to place: AppPlace) {
        (dailyPath, unlimitedPath, minigamesPath, settingsPath) = ([], [], [], [])
        let path = [place.page].compactMap(\.self)
        switch place.tab {
        case .daily: dailyPath = path
        case .unlimited: unlimitedPath = path
        case .minigames: minigamesPath = path
        case .home, .settings: break
        }
        tab = place.tab
    }

    func openTutorial() {
        settingsPath = [.settings(.tutorial)]
        tab = .settings
    }

    func openImageCredit() {
        settingsPath = [.settings(.imageCredit)]
        tab = .settings
    }

    private func save() {
        let page = SavedPage(
            tab: tab,
            unlimited: unlimitedPath.compactMap { if case .unlimited(let mode) = $0 { mode } else { nil } },
            settings: settingsPath.compactMap { if case .settings(let page) = $0 { page } else { nil } },
            daily: dailyPath.compactMap { if case .daily(let challenge) = $0 { challenge } else { nil } },
            airports: minigamesPath.compactMap { if case .airport(let mode) = $0 { mode } else { nil } },
            impostor: minigamesPath.compactMap { if case .impostor(let mode) = $0 { mode } else { nil } },
            quiz: minigamesPath.compactMap { if case .quiz(let mode) = $0 { mode } else { nil } },
            soundboard: minigamesPath.contains(.soundboard),
            todayInAviation: minigamesPath.contains(.todayInAviation)
        )
        defaults.set(try? JSONEncoder().encode(page), forKey: Self.pageKey)

        let path: [AppPage] = switch tab {
        case .home: []
        case .daily: dailyPath
        case .unlimited: unlimitedPath
        case .minigames: minigamesPath
        case .settings: settingsPath
        }
        if let place = AppPlace(tab: tab, page: path.last) {
            defaults.set(place.rawValue, forKey: Self.placeKey)
        }
    }
}
