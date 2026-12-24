import Foundation
import Observation

/// The guessing game for one airport mode. There is no limit on guesses. The round is saved after
/// every change, so it is still there after leaving the page or closing the app.
@MainActor @Observable
final class AirportGame {
    enum Outcome: String, Codable {
        case playing, won, skipped
    }

    /// Everything needed to continue a round later. Airports are saved by id.
    private struct SavedRound: Codable {
        let airport: Int
        let upcoming: [Int]
        let guesses: [Int]
        let selection: Int?
        let outcome: Outcome
        /// The highest id in the list back then.
        let newest: Int
        /// Everything in the list back then. Rounds from older versions don't have it.
        let known: [Int]?
    }

    private static var sessions: [AirportMode: AirportGame] = [:]

    let mode: AirportMode
    private(set) var airport: Airport
    private(set) var guesses: [Airport] = []
    private(set) var outcome = Outcome.playing
    /// What the menu is set to, or nil if nothing was picked yet.
    private(set) var selection: Airport?
    /// Every airport that can come up, by name.
    let options: [Airport]

    private let defaults: UserDefaults
    private let statistics: Statistics
    /// The airports still to come, in random order, so none repeats until all were shown.
    private var upcoming: [Airport]

    /// The open game of a mode, continued from where it was left.
    static func session(for mode: AirportMode) -> AirportGame {
        if let game = sessions[mode] { return game }
        let game = AirportGame(mode: mode, list: Airport.all.filter { $0.hasPhoto(for: mode) })
        sessions[mode] = game
        return game
    }

    /// The airport of a round that isn't over yet, without opening the game.
    static func openAirport(in mode: AirportMode, defaults: UserDefaults = .standard) -> Int? {
        guard let data = defaults.data(forKey: "round.airport.\(mode.rawValue)"),
              let round = try? JSONDecoder().decode(SavedRound.self, from: data),
              round.outcome == .playing
        else { return nil }
        return round.airport
    }

    /// Call this after replacing the saved rounds.
    static func closeSessions() {
        sessions = [:]
    }

    init(mode: AirportMode, list: [Airport], defaults: UserDefaults = .standard, statistics: Statistics = .shared) {
        self.mode = mode
        self.defaults = defaults
        self.statistics = statistics
        options = list.sorted { $0.location.localizedStandardCompare($1.location) == .orderedAscending }
        var deck = list.shuffled()
        airport = deck.removeLast()
        upcoming = deck
        if !restore() { save() }
    }

    /// The first try gives 100 points, and every wrong guess before the right one takes 5 away.
    static func points(forGuesses count: Int) -> Int {
        max(10, 100 - 5 * (count - 1))
    }

    /// Guessing the same airport twice would only cost points.
    var canGuess: Bool {
        guard outcome == .playing, let selection else { return false }
        return !guesses.contains { $0.id == selection.id }
    }

    func select(_ choice: Airport) {
        guard outcome == .playing else { return }
        selection = choice
        save()
    }

    func submitGuess() {
        guard canGuess, let selection else { return }
        guesses.append(selection)
        statistics.recordGuess(in: mode)
        if selection.id == airport.id {
            outcome = .won
            statistics.recordWin(in: mode, points: Self.points(forGuesses: guesses.count))
        }
        self.selection = nil
        save()
    }

    /// Shows the answer without any points, and erases the guesses.
    func skip() {
        guard outcome == .playing else { return }
        guesses = []
        selection = nil
        outcome = .skipped
        save()
    }

    func nextRound() {
        guard outcome != .playing else { return }
        if upcoming.isEmpty {
            // Everything was shown: start over, without repeating the last one right away.
            upcoming = options.filter { $0.id != airport.id }.shuffled()
        }
        airport = upcoming.removeLast()
        guesses = []
        selection = nil
        outcome = .playing
        save()
    }

    /// Starts over with a certain airport, and all others in random order after it.
    func start(with id: Int) {
        guard let chosen = options.first(where: { $0.id == id }) else { return }
        airport = chosen
        upcoming = options.filter { $0.id != id }.shuffled()
        guesses = []
        selection = nil
        outcome = .playing
        save()
    }

    // MARK: Saving

    private var saveKey: String { "round.airport.\(mode.rawValue)" }

    private func save() {
        let round = SavedRound(
            airport: airport.id,
            upcoming: upcoming.map(\.id),
            guesses: guesses.map(\.id),
            selection: selection?.id,
            outcome: outcome,
            newest: options.map(\.id).max() ?? 0,
            known: options.map(\.id)
        )
        defaults.set(try? JSONEncoder().encode(round), forKey: saveKey)
    }

    /// Returns false if there is no saved round, or its airport no longer has a picture.
    private func restore() -> Bool {
        let byID = Dictionary(uniqueKeysWithValues: options.map { ($0.id, $0) })
        guard let data = defaults.data(forKey: saveKey),
              let round = try? JSONDecoder().decode(SavedRound.self, from: data),
              let current = byID[round.airport]
        else { return false }

        airport = current
        upcoming = round.upcoming.compactMap { byID[$0] }
        // Airports that an update added since then are mixed in, instead of coming after all the others.
        let added = options.filter { option in
            if let known = round.known { return !known.contains(option.id) }
            // Incheon was already in the list when it got its satellite image.
            return option.id > round.newest || (mode == .satellite && option.iata == "ICN")
        }
        if !added.isEmpty { upcoming = (upcoming + added).shuffled() }
        guesses = round.guesses.compactMap { byID[$0] }
        selection = round.selection.flatMap { byID[$0] }
        outcome = round.outcome
        return true
    }
}
