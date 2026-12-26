import Foundation
import Observation

/// The quiz in one mode. The question is saved after every change, so it is still there after
/// leaving the page or closing the app.
@MainActor @Observable
final class QuizGame {
    /// Everything needed to continue later. Questions are saved by id.
    private struct SavedQuestion: Codable {
        let question: Int
        let order: [Int]
        let picked: Int?
        let upcoming: [Int]
        /// The highest id there was, to notice questions from an update. Missing in older saves.
        let newest: Int?
    }

    /// The highest id before new questions were noticed.
    private static let firstNewest = 100

    private static var sessions: [QuizMode: QuizGame] = [:]

    let mode: QuizMode
    private(set) var question: QuizQuestion
    /// The positions of the options in the question's list, in the order they are shown.
    private(set) var order: [Int] = []
    /// The option that was tapped, or nil if this question isn't answered yet.
    private(set) var picked: Int?

    private let defaults: UserDefaults
    private let statistics: Statistics
    private let list: [QuizQuestion]
    /// The questions still to come, in random order, so none repeats until all were asked.
    private var upcoming: [QuizQuestion]

    /// The open quiz of a mode, continued from where it was left.
    static func session(for mode: QuizMode) -> QuizGame {
        if let game = sessions[mode] { return game }
        let game = QuizGame(mode: mode)
        sessions[mode] = game
        return game
    }

    /// The question that isn't answered yet, without opening the quiz.
    static func openQuestion(in mode: QuizMode, defaults: UserDefaults = .standard) -> Int? {
        guard let data = defaults.data(forKey: saveKey(mode)),
              let saved = try? JSONDecoder().decode(SavedQuestion.self, from: data),
              saved.picked == nil
        else { return nil }
        return saved.question
    }

    /// Call this after replacing the saved questions.
    static func closeSessions() {
        sessions = [:]
    }

    init(mode: QuizMode, defaults: UserDefaults = .standard, statistics: Statistics = .shared) {
        self.mode = mode
        self.defaults = defaults
        self.statistics = statistics
        list = mode.questions
        var deck = list.shuffled()
        question = deck.removeLast()
        upcoming = deck
        if !restore() { ask(question) }
    }

    var isAnswered: Bool { picked != nil }
    var isCorrect: Bool { picked == Self.rightOption }

    static let rightOption = 0

    func pick(_ option: Int) {
        guard !isAnswered, order.contains(option) else { return }
        picked = option
        statistics.recordAnswer(in: mode, isCorrect: isCorrect)
        save()
    }

    func nextQuestion() {
        guard isAnswered else { return }
        if upcoming.isEmpty {
            // Everything was asked: start over, without repeating the last one right away.
            upcoming = list.filter { $0.id != question.id }.shuffled()
        }
        ask(upcoming.removeLast())
    }

    /// Starts over with a certain question, and all others in random order after it.
    func start(with id: Int) {
        guard let chosen = list.first(where: { $0.id == id }) else { return }
        upcoming = list.filter { $0.id != id }.shuffled()
        ask(chosen)
    }

    private func ask(_ new: QuizQuestion) {
        question = new
        order = new.options.indices.shuffled()
        picked = nil
        save()
    }

    // MARK: Saving

    private static func saveKey(_ mode: QuizMode) -> String { "round.quiz.\(mode.rawValue)" }

    private func save() {
        let saved = SavedQuestion(
            question: question.id,
            order: order,
            picked: picked,
            upcoming: upcoming.map(\.id),
            newest: list.map(\.id).max()
        )
        defaults.set(try? JSONEncoder().encode(saved), forKey: Self.saveKey(mode))
    }

    /// Returns false if there is no saved question, or it is no longer used.
    private func restore() -> Bool {
        guard let data = defaults.data(forKey: Self.saveKey(mode)),
              let saved = try? JSONDecoder().decode(SavedQuestion.self, from: data),
              let current = list.first(where: { $0.id == saved.question }),
              saved.order.sorted() == Array(current.options.indices)
        else { return false }
        let byID = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        question = current
        order = saved.order
        picked = saved.picked
        upcoming = saved.upcoming.compactMap { byID[$0] }
        // Questions from an update are mixed in, instead of waiting until all others were asked.
        let new = list.filter { $0.id > saved.newest ?? Self.firstNewest && $0.id != current.id }
        if !new.isEmpty {
            let waiting = Set(upcoming.map(\.id))
            upcoming = (upcoming + new.filter { !waiting.contains($0.id) }).shuffled()
            save()
        }
        return true
    }
}
