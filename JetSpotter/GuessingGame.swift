import Foundation
import Observation
import WidgetKit

/// The guessing game for one Unlimited mode, or for a daily challenge. The round is saved after every change,
/// so it is still there after leaving the page or closing the app.
@MainActor @Observable
final class GuessingGame {
    enum Outcome: String, Codable {
        case playing, won, lost
    }

    enum BoxColor {
        case empty, correct, wrong
        /// Only in the answer row: guessed right at some point, or never.
        case foundEarlier, neverFound
    }

    struct Box {
        var text = ""
        var color = BoxColor.empty
    }

    /// Everything needed to continue a round later.
    private struct SavedRound: Codable {
        let aircraft: Int
        let upcoming: [Int]
        let guesses: [[GuessField: String]]
        let selection: [GuessField: String]
        let outcome: Outcome
        /// The highest id in the list back then. Missing in older saves.
        let newest: Int?
    }

    static let maxGuesses = 5
    /// The highest id there was before saves included it.
    private static let newestInOlderSaves = 300
    /// How far the photo is zoomed in for each guess. The last guess shows all of it.
    private static let zoomLevels: [Double] = [6, 4, 2.5, 1.6, 1]
    private static var sessions: [UnlimitedMode: GuessingGame] = [:]
    private static var dailySessions: [DailyChallenge.Kind: GuessingGame] = [:]

    /// Decides what to guess. Daily challenges are based on Hard.
    let mode: UnlimitedMode
    /// nil in the Unlimited modes.
    let challenge: DailyChallenge?
    private(set) var aircraft: Aircraft
    private(set) var guesses: [[GuessField: String]] = []
    private(set) var outcome = Outcome.playing
    /// What the menus are set to. There is no sub-variant if the chosen variant has none.
    private(set) var selection: [GuessField: String] = [:]

    private let list: [Aircraft]
    private let manufacturers: [String]
    private let airlines: [String]
    private let variants: [String: [String]]
    private let subvariants: [String: [String]]
    private let defaults: UserDefaults
    private let statistics: Statistics
    /// The aircraft still to come, in random order, so none repeats until all were shown.
    private var upcoming: [Aircraft]

    /// The open game of a mode, continued from where it was left.
    static func session(for mode: UnlimitedMode) -> GuessingGame {
        if let game = sessions[mode] { return game }
        let game = GuessingGame(mode: mode, list: mode.aircraft)
        sessions[mode] = game
        return game
    }

    /// The game of a daily challenge, continued from where it was left.
    static func daily(_ challenge: DailyChallenge) -> GuessingGame {
        if let game = dailySessions[challenge.kind], game.challenge == challenge { return game }
        let game = GuessingGame(mode: .hard, challenge: challenge, list: challenge.kind.aircraft)
        dailySessions[challenge.kind] = game
        return game
    }

    /// The aircraft of a round that isn't over yet, without opening the game.
    static func openAircraft(in mode: UnlimitedMode, defaults: UserDefaults = .standard) -> Int? {
        guard let data = defaults.data(forKey: "round.\(mode.rawValue)"),
              let round = try? JSONDecoder().decode(SavedRound.self, from: data),
              round.outcome == .playing
        else { return nil }
        return round.aircraft
    }

    /// How today's challenge went.
    private static func dailyResult(of kind: DailyChallenge.Kind, in defaults: UserDefaults) -> DailyProgress.Result {
        let key = "\(dailyKeyPrefix(kind))\(DailyChallenge.today)"
        let round = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(SavedRound.self, from: $0) }
        return switch round?.outcome {
        case .playing, nil: .notCompleted
        case .won: .completed
        case .lost: .outOfGuesses
        }
    }

    /// Today's challenges that aren't over yet. A lost one is over too.
    static func unfinishedChallenges(defaults: UserDefaults = .standard, statistics: Statistics = .shared) -> [DailyChallenge.Kind] {
        DailyChallenge.Kind.allCases.filter { kind in
            // Restore Data brings back the statistics, but not the round.
            let saved = statistics.summary(on: DailyChallenge.today).daily[kind]?.today
            return dailyResult(of: kind, in: defaults) == .notCompleted && saved != .completed && saved != .lost
        }
    }

    /// Tells the daily widgets and notifications how today's challenges went.
    static func shareDailyProgress(defaults: UserDefaults = .standard) {
        DailyNotifications.update()
        let progress = DailyProgress(
            day: DailyChallenge.today,
            jets: dailyResult(of: .jets, in: defaults),
            turboprops: dailyResult(of: .turboprops, in: defaults)
        )
        guard progress != DailyProgress.shared else { return }
        progress.share()
        for kind in DailyChallenge.Kind.allCases {
            WidgetCenter.shared.reloadTimelines(ofKind: kind.widgetName)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: DailyProgress.lockScreenWidgetName)
    }

    /// Call this after replacing the saved rounds.
    static func closeSessions() {
        sessions = [:]
        dailySessions = [:]
    }

    init(
        mode: UnlimitedMode,
        challenge: DailyChallenge? = nil,
        list: [Aircraft],
        defaults: UserDefaults = .standard,
        statistics: Statistics = .shared
    ) {
        self.mode = mode
        self.challenge = challenge
        self.list = list
        self.defaults = defaults
        self.statistics = statistics
        manufacturers = GuessField.manufacturer.options(in: list)
        airlines = GuessField.airline.options(in: list)
        variants = Dictionary(grouping: list) { $0.manufacturer }
            .mapValues(GuessField.variant.options(in:))
        subvariants = Dictionary(grouping: list) { GuessField.variant.answer(for: $0) ?? "" }
            .mapValues(GuessField.subvariant.options(in:))
        if let challenge {
            aircraft = challenge.aircraft(in: list)
            upcoming = []
        } else {
            var deck = list.shuffled()
            aircraft = deck.removeLast()
            upcoming = deck
        }

        if !restore() {
            resetSelection()
            save()
            removeOldChallenges()
        }
    }

    var title: String { challenge?.kind.title ?? mode.title }

    var fields: [GuessField] { mode.fields }

    var guessesLeft: Int { Self.maxGuesses - guesses.count }

    var zoom: Double {
        outcome == .playing ? Self.zoomLevels[guesses.count] : 1
    }

    /// The variants follow the chosen manufacturer, and the sub-variants the chosen variant.
    func options(for field: GuessField) -> [String] {
        switch field {
        case .manufacturer: manufacturers
        case .variant: variants[selection[.manufacturer] ?? ""] ?? []
        case .subvariant: subvariants[selection[.variant] ?? ""] ?? []
        case .airline: airlines
        }
    }

    /// The menus that depend on this one go back to their first option.
    func select(_ value: String, for field: GuessField) {
        guard outcome == .playing, selection[field] != value else { return }
        selection[field] = value
        switch field {
        case .manufacturer: resetSelection(of: [.variant, .subvariant])
        case .variant: resetSelection(of: [.subvariant])
        case .subvariant, .airline: break
        }
        save()
    }

    func submitGuess() {
        guard outcome == .playing else { return }
        guesses.append(selection)
        if fields.allSatisfy({ isCorrect(selection, $0) }) {
            outcome = .won
        } else if guessesLeft == 0 {
            outcome = .lost
        }
        save()
        updateStatistics()
    }

    private func updateStatistics() {
        if let challenge {
            if guesses.count == 1 { statistics.recordAttempt(of: challenge) }
            switch outcome {
            case .playing: break
            case .won: statistics.recordWin(of: challenge, guessesLeft: guessesLeft)
            case .lost: statistics.recordLoss(of: challenge)
            }
            if outcome != .playing { Self.shareDailyProgress() }
        } else if outcome == .won {
            statistics.recordWin(in: mode, guessesLeft: guessesLeft)
        }
    }

    /// Whether the last guess got at least one part right.
    var lastGuessFoundSomething: Bool {
        guard let guess = guesses.last else { return false }
        return fields.contains { isCorrect(guess, $0) }
    }

    func nextRound() {
        // A daily challenge has only one aircraft.
        guard outcome != .playing, challenge == nil else { return }
        if upcoming.isEmpty {
            // Everything was shown: start over, without repeating the last one right away.
            upcoming = list.filter { $0.id != aircraft.id }.shuffled()
        }
        aircraft = upcoming.removeLast()
        guesses = []
        outcome = .playing
        resetSelection()
        save()
    }

    /// Starts over with a certain aircraft, and all others in random order after it.
    func start(with id: Int) {
        guard challenge == nil, let chosen = list.first(where: { $0.id == id }) else { return }
        aircraft = chosen
        upcoming = list.filter { $0.id != id }.shuffled()
        guesses = []
        outcome = .playing
        resetSelection()
        save()
    }

    /// Rows 0 to 4 are the guesses. Row 5 shows the answer after running out of guesses.
    func box(row: Int, _ field: GuessField) -> Box {
        if guesses.indices.contains(row) {
            return Box(
                text: guesses[row][field] ?? GuessField.none,
                color: isCorrect(guesses[row], field) ? .correct : .wrong
            )
        }
        if row == Self.maxGuesses, outcome == .lost {
            let wasFound = guesses.contains { isCorrect($0, field) }
            return Box(
                text: field.answer(for: aircraft) ?? GuessField.none,
                color: wasFound ? .foundEarlier : .neverFound
            )
        }
        return Box()
    }

    private func isCorrect(_ guess: [GuessField: String], _ field: GuessField) -> Bool {
        // A sub-variant only counts for the right variant: a 737 -300 is not a 777-300.
        if field == .subvariant, !isCorrect(guess, .variant) { return false }
        return guess[field] == field.answer(for: aircraft)
    }

    /// Menus start on their first real option. "None" is above it, but has to be picked.
    private func resetSelection(of changed: [GuessField] = GuessField.allCases) {
        for field in changed where fields.contains(field) {
            selection[field] = options(for: field).first { $0 != GuessField.none }
        }
    }

    // MARK: Saving

    private static func dailyKeyPrefix(_ kind: DailyChallenge.Kind) -> String {
        switch kind {
        case .jets: "round.daily."
        case .turboprops: "round.dailyTurboprop."
        }
    }

    private var saveKey: String {
        challenge.map { "\(Self.dailyKeyPrefix($0.kind))\($0.day)" } ?? "round.\(mode.rawValue)"
    }

    /// Each day has its own save, so rounds from earlier days are no longer needed.
    /// Yesterday's is kept, since it may still be open at midnight.
    private func removeOldChallenges() {
        guard let challenge else { return }
        let prefix = Self.dailyKeyPrefix(challenge.kind)
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            if let day = Int(key.dropFirst(prefix.count)), day < challenge.day - 1 {
                defaults.removeObject(forKey: key)
            }
        }
    }

    private func save() {
        let round = SavedRound(
            aircraft: aircraft.id,
            upcoming: upcoming.map(\.id),
            guesses: guesses,
            selection: selection,
            outcome: outcome,
            newest: list.map(\.id).max()
        )
        defaults.set(try? JSONEncoder().encode(round), forKey: saveKey)
    }

    /// Returns false if there is no saved round, or it no longer fits the aircraft list.
    private func restore() -> Bool {
        guard let data = defaults.data(forKey: saveKey),
              let round = try? JSONDecoder().decode(SavedRound.self, from: data),
              let current = list.first(where: { $0.id == round.aircraft }),
              round.guesses.count < Self.maxGuesses || round.outcome != .playing
        else { return false }

        let byID = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        aircraft = current
        upcoming = round.upcoming.compactMap { byID[$0] }
        // Aircraft that an update added since then are mixed in, instead of coming after all the others.
        let added = list.filter { $0.id > round.newest ?? Self.newestInOlderSaves }
        if challenge == nil, !added.isEmpty {
            upcoming = (upcoming + added).shuffled()
        }
        guesses = round.guesses
        outcome = round.outcome
        selection = round.selection
        return true
    }
}
