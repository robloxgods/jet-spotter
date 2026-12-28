import SwiftUI
import UIKit

/// Everything a Save Key holds.
struct SaveData: Equatable {
    struct Settings: Equatable {
        var theme = AppTheme.system
        var textSize = TextSize.normal
        var icon = AppIcon.concorde
        var menuBarPosition = MenuBarPosition.middle
        var restartsOnLastPage = false
        var unlocksLandscape = false
        var remembersMenuBar = false
        var hidesMenuBar = false
        var playsHaptics = false
        var usesMiles = false
        var allowsImageZoom = false
        var mutesSoundboardOnSilent = true
        var language = AppLanguage.device
        var translatesManufacturers = false
        var translatesAirlines = false
        var enablesNotifications = true
        var notifiesAboutNewChallenges = true
        var warnsBeforeChallengesEnd = true
        var notifiesAboutHistory = true
    }

    /// The day it was saved, see DailyChallenge.day. Streaks count back from here.
    var day = DailyChallenge.today
    var settings = Settings()
    var statistics = Statistics.Summary()
    /// Where the player last was, not counting the Settings pages.
    var place = AppPlace.home
    /// What is being guessed in each mode, by id. Modes that are not in the middle of a round are missing.
    var aircraft: [UnlimitedMode: Int] = [:]
    var airports: [AirportMode: Int] = [:]
    /// The question that isn't answered yet in each quiz, by id.
    var quizzes: [QuizMode: Int] = [:]
    /// See MaxPhoto.
    var hasFoundMaxPhoto = false
}

// MARK: - Reading and replacing what is saved on the device

extension SaveData {
    static let unlimitedModes = UnlimitedCategory.allCases.flatMap(\.modes)

    static func current(in defaults: UserDefaults = .standard) -> SaveData {
        func choice<Choice: RawRepresentable>(_ key: String, or standard: Choice) -> Choice {
            (defaults.object(forKey: key) as? Choice.RawValue).flatMap { Choice(rawValue: $0) } ?? standard
        }
        var data = SaveData()
        data.settings = Settings(
            theme: choice(AppTheme.storageKey, or: .system),
            textSize: choice(TextSize.storageKey, or: .normal),
            icon: AppIconChoice.shared.icon,
            menuBarPosition: choice(MenuBarPosition.storageKey, or: .middle),
            restartsOnLastPage: defaults.bool(forKey: AppNavigation.restartKey),
            unlocksLandscape: defaults.bool(forKey: Orientation.storageKey),
            remembersMenuBar: defaults.bool(forKey: MenuBarHiding.memoryKey),
            hidesMenuBar: defaults.bool(forKey: MenuBarHiding.storageKey),
            playsHaptics: defaults.bool(forKey: Haptics.storageKey),
            usesMiles: defaults.bool(forKey: DistanceUnit.milesKey),
            allowsImageZoom: defaults.bool(forKey: ImageZoom.storageKey),
            mutesSoundboardOnSilent: defaults.object(forKey: Soundboard.muteKey) as? Bool ?? true,
            language: choice(AppLanguage.storageKey, or: .device),
            translatesManufacturers: defaults.bool(forKey: Localizer.manufacturersKey),
            translatesAirlines: defaults.bool(forKey: Localizer.airlinesKey),
            enablesNotifications: DailyNotifications.isOn(DailyNotifications.enabledKey, in: defaults),
            notifiesAboutNewChallenges: DailyNotifications.isOn(DailyNotifications.newChallengesKey, in: defaults),
            warnsBeforeChallengesEnd: DailyNotifications.isOn(DailyNotifications.warningsKey, in: defaults),
            notifiesAboutHistory: DailyNotifications.isOn(DailyNotifications.historyKey, in: defaults)
        )
        data.statistics = Statistics.shared.summary(on: data.day)
        data.place = choice(AppNavigation.placeKey, or: .home)
        for mode in unlimitedModes { data.aircraft[mode] = GuessingGame.openAircraft(in: mode) }
        for mode in AirportMode.allCases { data.airports[mode] = AirportGame.openAirport(in: mode) }
        for mode in QuizMode.allCases { data.quizzes[mode] = QuizGame.openQuestion(in: mode) }
        data.hasFoundMaxPhoto = defaults.bool(forKey: MaxPhoto.foundKey)
        return data
    }

    /// Replaces everything on this device, apart from what a Save Key does not have.
    func restore(in defaults: UserDefaults = .standard) {
        Self.removeAll(from: defaults, except: [
            UserID.storageKey, PullUpAircraft.storageKey, Welcome.acceptedKey, Soundboard.disclaimerKey,
        ])
        defaults.set(settings.theme.rawValue, forKey: AppTheme.storageKey)
        defaults.set(settings.textSize.rawValue, forKey: TextSize.storageKey)
        defaults.set(settings.menuBarPosition.rawValue, forKey: MenuBarPosition.storageKey)
        defaults.set(settings.restartsOnLastPage, forKey: AppNavigation.restartKey)
        defaults.set(settings.unlocksLandscape, forKey: Orientation.storageKey)
        defaults.set(settings.remembersMenuBar, forKey: MenuBarHiding.memoryKey)
        defaults.set(settings.hidesMenuBar, forKey: MenuBarHiding.storageKey)
        defaults.set(settings.playsHaptics, forKey: Haptics.storageKey)
        defaults.set(settings.usesMiles, forKey: DistanceUnit.milesKey)
        defaults.set(settings.allowsImageZoom, forKey: ImageZoom.storageKey)
        defaults.set(settings.mutesSoundboardOnSilent, forKey: Soundboard.muteKey)
        defaults.set(settings.language.rawValue, forKey: AppLanguage.storageKey)
        defaults.set(settings.translatesManufacturers, forKey: Localizer.manufacturersKey)
        defaults.set(settings.translatesAirlines, forKey: Localizer.airlinesKey)
        defaults.set(settings.enablesNotifications, forKey: DailyNotifications.enabledKey)
        defaults.set(settings.notifiesAboutNewChallenges, forKey: DailyNotifications.newChallengesKey)
        defaults.set(settings.warnsBeforeChallengesEnd, forKey: DailyNotifications.warningsKey)
        defaults.set(settings.notifiesAboutHistory, forKey: DailyNotifications.historyKey)
        defaults.set(hasFoundMaxPhoto, forKey: MaxPhoto.foundKey)
        Statistics.shared.replace(with: statistics, from: day)
        for (mode, id) in aircraft { GuessingGame.session(for: mode).start(with: id) }
        for (mode, id) in airports { AirportGame.session(for: mode).start(with: id) }
        for (mode, id) in quizzes { QuizGame.session(for: mode).start(with: id) }
        AppIconChoice.shared.change(to: settings.icon)
        Orientation.update()
        GuessingGame.shareDailyProgress()
    }

    /// Makes the app like it was just installed.
    static func eraseAll(in defaults: UserDefaults = .standard) {
        removeAll(from: defaults, except: [])
        Statistics.shared.replace(with: Statistics.Summary(), from: DailyChallenge.today)
        AppIconChoice.shared.change(to: .concorde)
        Orientation.update()
        GuessingGame.shareDailyProgress()
    }

    private static func removeAll(from defaults: UserDefaults, except kept: Set<String>) {
        // One by one, since the open pages only notice changes to single keys.
        let saved = Bundle.main.bundleIdentifier.flatMap(defaults.persistentDomain(forName:)) ?? [:]
        for key in saved.keys where !kept.contains(key) { defaults.removeObject(forKey: key) }
        GuessingGame.closeSessions()
        AirportGame.closeSessions()
        ImpostorGame.closeSessions()
        QuizGame.closeSessions()
    }
}

// MARK: - Places

extension AppPlace {
    /// Nil for Settings.
    init?(tab: AppTab, page: AppPage?) {
        guard tab != .settings,
              let place = Self.allCases.first(where: { $0.tab == tab && $0.hasSamePage(as: page) })
        else { return nil }
        self = place
    }

    var tab: AppTab {
        switch self {
        case .home: .home
        case .daily, .dailyJets, .dailyTurboprops: .daily
        case .minigames, .airportImage, .airportSatellite, .impostorJets, .impostorTurboprops, .impostorMixed,
             .quizCasual, .quizThorough, .soundboard, .todayInAviation: .minigames
        default: .unlimited
        }
    }

    /// Nil for the first page of a tab.
    var page: AppPage? {
        switch self {
        case .home, .daily, .unlimited, .minigames: nil
        case .dailyJets: .daily(DailyChallenge(kind: .jets, day: DailyChallenge.today))
        case .dailyTurboprops: .daily(DailyChallenge(kind: .turboprops, day: DailyChallenge.today))
        case .airportImage: .airport(.image)
        case .airportSatellite: .airport(.satellite)
        case .impostorJets: .impostor(.jets)
        case .impostorTurboprops: .impostor(.turboprops)
        case .impostorMixed: .impostor(.mixed)
        case .quizCasual: .quiz(.casual)
        case .quizThorough: .quiz(.thorough)
        case .soundboard: .soundboard
        case .todayInAviation: .todayInAviation
        default: UnlimitedMode(rawValue: rawValue).map(AppPage.unlimited)
        }
    }

    private func hasSamePage(as other: AppPage?) -> Bool {
        // The day doesn't matter, since only today's challenge can be opened.
        if case .daily(let mine)? = page, case .daily(let theirs)? = other { return mine.kind == theirs.kind }
        return page == other
    }
}
