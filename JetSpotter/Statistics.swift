import Foundation
import Observation

/// The score, solved puzzles and daily streaks. Saved on the device after every change.
@MainActor @Observable
final class Statistics {
    static let shared = Statistics()
    private static let saveKey = "statistics"

    private struct Saved: Codable {
        var score = 0
        /// Solved puzzles by mode name.
        var solved: [String: Int] = [:]
        // The days of daily challenges, see DailyChallenge.day.
        var attemptedDays: Set<Int> = []
        var completedDays: Set<Int> = []
        var lostDays: Set<Int> = []
    }

    private var saved: Saved {
        didSet { defaults.set(try? JSONEncoder().encode(saved), forKey: Self.saveKey) }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        saved = defaults.data(forKey: Self.saveKey)
            .flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
    }

    var score: Int { saved.score }

    func solved(_ mode: UnlimitedMode) -> Int { saved.solved[mode.rawValue] ?? 0 }

    /// All modes and the daily challenges together.
    var totalSolved: Int { saved.solved.values.reduce(0, +) + dailyCompleted }

    var dailyAttempted: Int { saved.attemptedDays.count }

    var dailyCompleted: Int { saved.completedDays.count }

    func attemptStreak(on today: DailyChallenge = .today) -> Int {
        streak(of: saved.attemptedDays, on: today.day)
    }

    /// Running out of guesses ends this streak right away.
    func completionStreak(on today: DailyChallenge = .today) -> Int {
        saved.lostDays.contains(today.day) ? 0 : streak(of: saved.completedDays, on: today.day)
    }

    /// Days in a row up to today. Today's challenge may still be open, so a streak
    /// that reaches yesterday is not over yet.
    private func streak(of days: Set<Int>, on today: Int) -> Int {
        var day = days.contains(today) ? today : today - 1
        var count = 0
        while days.contains(day) {
            count += 1
            day -= 1
        }
        return count
    }

    // MARK: Recording

    func recordWin(in mode: UnlimitedMode, guessesLeft: Int) {
        saved.solved[mode.rawValue, default: 0] += 1
        saved.score += guessesLeft * mode.scoreMultiplier + 1
    }

    /// Called for the first guess of a daily challenge.
    func recordAttempt(of challenge: DailyChallenge) {
        saved.attemptedDays.insert(challenge.day)
    }

    func recordWin(of challenge: DailyChallenge, guessesLeft: Int) {
        guard !saved.completedDays.contains(challenge.day) else { return }
        saved.completedDays.insert(challenge.day)
        saved.score += guessesLeft * 10 + 50
    }

    func recordLoss(of challenge: DailyChallenge) {
        saved.lostDays.insert(challenge.day)
    }
}
