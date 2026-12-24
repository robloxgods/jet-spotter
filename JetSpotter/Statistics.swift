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
        // The days of the jet challenges, see DailyChallenge.day.
        var attemptedDays: Set<Int> = []
        var completedDays: Set<Int> = []
        var lostDays: Set<Int> = []
        /// Missing in saves from before the turboprop challenge.
        var turboprops: DailyDays?
        /// By mode name. Missing in saves from before the airport modes.
        var airports: [String: AirportCount]?

        subscript(kind: DailyChallenge.Kind) -> DailyDays {
            get {
                switch kind {
                case .jets: DailyDays(attempted: attemptedDays, completed: completedDays, lost: lostDays)
                case .turboprops: turboprops ?? DailyDays()
                }
            }
            set {
                switch kind {
                case .jets: (attemptedDays, completedDays, lostDays) = (newValue.attempted, newValue.completed, newValue.lost)
                case .turboprops: turboprops = newValue
                }
            }
        }
    }

    private struct DailyDays: Codable {
        var attempted: Set<Int> = []
        var completed: Set<Int> = []
        var lost: Set<Int> = []
    }

    private struct AirportCount: Codable {
        /// Skipped airports don't count, but the guesses on them do.
        var solved = 0
        var guesses = 0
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

    func solved(_ mode: AirportMode) -> Int { saved.airports?[mode.rawValue]?.solved ?? 0 }

    func guesses(in mode: AirportMode) -> Int { saved.airports?[mode.rawValue]?.guesses ?? 0 }

    var totalAirportGuesses: Int { AirportMode.allCases.map(guesses(in:)).reduce(0, +) }

    /// All modes and the daily challenges together.
    var totalSolved: Int {
        saved.solved.values.reduce(0, +) + AirportMode.allCases.map(solved).reduce(0, +)
            + dailyCompleted(.jets) + dailyCompleted(.turboprops)
    }

    func dailyAttempted(_ kind: DailyChallenge.Kind) -> Int { saved[kind].attempted.count }

    func dailyCompleted(_ kind: DailyChallenge.Kind) -> Int { saved[kind].completed.count }

    func attemptStreak(_ kind: DailyChallenge.Kind, on today: Int = DailyChallenge.today) -> Int {
        streak(of: saved[kind].attempted, on: today)
    }

    /// Running out of guesses ends this streak right away.
    func completionStreak(_ kind: DailyChallenge.Kind, on today: Int = DailyChallenge.today) -> Int {
        saved[kind].lost.contains(today) ? 0 : streak(of: saved[kind].completed, on: today)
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

    func recordGuess(in mode: AirportMode) {
        saved.airports = saved.airports ?? [:]
        saved.airports?[mode.rawValue, default: AirportCount()].guesses += 1
    }

    func recordWin(in mode: AirportMode, points: Int) {
        saved.airports = saved.airports ?? [:]
        saved.airports?[mode.rawValue, default: AirportCount()].solved += 1
        saved.score += points
    }

    /// Called for the first guess of a daily challenge.
    func recordAttempt(of challenge: DailyChallenge) {
        saved[challenge.kind].attempted.insert(challenge.day)
    }

    /// Turboprop challenges score double.
    func recordWin(of challenge: DailyChallenge, guessesLeft: Int) {
        guard !saved[challenge.kind].completed.contains(challenge.day) else { return }
        saved[challenge.kind].completed.insert(challenge.day)
        saved.score += (guessesLeft * 10 + 50) * (challenge.kind == .turboprops ? 2 : 1)
    }

    func recordLoss(of challenge: DailyChallenge) {
        saved[challenge.kind].lost.insert(challenge.day)
    }
}
