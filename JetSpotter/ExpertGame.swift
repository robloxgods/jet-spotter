import Foundation
import Observation

@MainActor @Observable
final class ExpertGame {
    enum Outcome {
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

    static let maxGuesses = 5
    /// How far the photo is zoomed in for each guess. The last guess shows all of it.
    private static let zoomLevels: [Double] = [6, 4, 2.5, 1.6, 1]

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
    /// The aircraft still to come, in random order, so none repeats until all were shown.
    private var upcoming: [Aircraft]

    init(list: [Aircraft] = Aircraft.all) {
        self.list = list
        manufacturers = GuessField.manufacturer.options(in: list)
        airlines = GuessField.airline.options(in: list)
        variants = Dictionary(grouping: list) { $0.manufacturer }
            .mapValues(GuessField.variant.options(in:))
        subvariants = Dictionary(grouping: list) { GuessField.variant.answer(for: $0) ?? "" }
            .mapValues(GuessField.subvariant.options(in:))
        var deck = list.shuffled()
        aircraft = deck.removeLast()
        upcoming = deck
        resetSelection()
    }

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
        guard selection[field] != value else { return }
        selection[field] = value
        if field == .manufacturer {
            selection[.variant] = options(for: .variant).first
        }
        if field == .manufacturer || field == .variant {
            selection[.subvariant] = options(for: .subvariant).first
        }
    }

    func submitGuess() {
        guard outcome == .playing else { return }
        guesses.append(selection)
        if GuessField.allCases.allSatisfy({ isCorrect(selection, $0) }) {
            outcome = .won
        } else if guessesLeft == 0 {
            outcome = .lost
        }
    }

    func nextRound() {
        guard outcome != .playing else { return }
        if upcoming.isEmpty {
            // Everything was shown: start over, without repeating the last one right away.
            upcoming = list.filter { $0.id != aircraft.id }.shuffled()
        }
        aircraft = upcoming.removeLast()
        guesses = []
        outcome = .playing
        resetSelection()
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

    /// Every menu starts on its first option.
    private func resetSelection() {
        selection = [:]
        for field in GuessField.allCases {
            selection[field] = options(for: field).first
        }
    }
}
