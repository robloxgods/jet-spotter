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
        /// By mode name. Missing in saves from before Impostor Spot.
        var impostor: [String: ImpostorCount]?
        /// Answered questions by mode name, right or wrong. Missing in saves from before the Quizzes.
        var quiz: [String: Int]?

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

    private struct ImpostorCount: Codable {
        /// Every answered round.
        var done = 0
        /// Only the rounds where the impostor was found.
        var solved = 0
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

    func done(_ mode: ImpostorMode) -> Int { saved.impostor?[mode.rawValue]?.done ?? 0 }

    func solved(_ mode: ImpostorMode) -> Int { saved.impostor?[mode.rawValue]?.solved ?? 0 }

    var totalImpostorDone: Int { ImpostorMode.allCases.map(done).reduce(0, +) }

    /// Every answered question, right or wrong.
    func answered(_ mode: QuizMode) -> Int { saved.quiz?[mode.rawValue] ?? 0 }

    var totalAnswered: Int { QuizMode.allCases.map(answered).reduce(0, +) }

    /// All modes and the daily challenges together. Quizzes have their own total.
    var totalSolved: Int {
        saved.solved.values.reduce(0, +) + AirportMode.allCases.map(solved).reduce(0, +)
            + ImpostorMode.allCases.map(solved).reduce(0, +)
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

    func recordRound(in mode: ImpostorMode, isCorrect: Bool) {
        saved.impostor = saved.impostor ?? [:]
        saved.impostor?[mode.rawValue, default: ImpostorCount()].done += 1
        guard isCorrect else { return }
        saved.impostor?[mode.rawValue]?.solved += 1
        saved.score += ImpostorGame.points
    }

    func recordAnswer(in mode: QuizMode, isCorrect: Bool) {
        saved.quiz = saved.quiz ?? [:]
        saved.quiz?[mode.rawValue, default: 0] += 1
        if isCorrect { saved.score += mode.points }
    }

    /// Called for the first guess of a daily challenge.
    func recordAttempt(of challenge: DailyChallenge) {
        saved[challenge.kind].attempted.insert(challenge.day)
    }

    /// Turboprop challenges score double.
    func recordWin(of challenge: DailyChallenge, guessesLeft: Int) {
        guard !isOver(challenge) else { return }
        saved[challenge.kind].completed.insert(challenge.day)
        saved.score += (guessesLeft * 10 + 50) * (challenge.kind == .turboprops ? 2 : 1)
    }

    func recordLoss(of challenge: DailyChallenge) {
        guard !isOver(challenge) else { return }
        saved[challenge.kind].lost.insert(challenge.day)
    }

    /// Restoring a Save Key brings back the result of a challenge but not its guesses, so it can be
    /// played again. Only the first result counts.
    private func isOver(_ challenge: DailyChallenge) -> Bool {
        let days = saved[challenge.kind]
        return days.completed.contains(challenge.day) || days.lost.contains(challenge.day)
    }
}

// MARK: - Save Key

extension Statistics {
    /// How far the challenge of the day is.
    enum Today: CaseIterable {
        case notStarted, attempted, completed, lost
    }

    struct DailySummary: Equatable {
        var attempted = 0
        var completed = 0
        /// Up to today, or up to yesterday if today is still open.
        var attemptStreak = 0
        var completionStreak = 0
        var today = Today.notStarted
    }

    /// Everything on the Statistics page. It has no list of days, which would be too much for a Save Key.
    struct Summary: Equatable {
        var score = 0
        var solved: [UnlimitedMode: Int] = [:]
        var airportsSolved: [AirportMode: Int] = [:]
        var airportGuesses: [AirportMode: Int] = [:]
        var impostorDone: [ImpostorMode: Int] = [:]
        var impostorSolved: [ImpostorMode: Int] = [:]
        var quizAnswered: [QuizMode: Int] = [:]
        var daily: [DailyChallenge.Kind: DailySummary] = [:]
    }

    func summary(on today: Int) -> Summary {
        var summary = Summary(score: score)
        for mode in SaveData.unlimitedModes { summary.solved[mode] = solved(mode) }
        for mode in AirportMode.allCases {
            summary.airportsSolved[mode] = solved(mode)
            summary.airportGuesses[mode] = guesses(in: mode)
        }
        for mode in ImpostorMode.allCases {
            summary.impostorDone[mode] = done(mode)
            summary.impostorSolved[mode] = solved(mode)
        }
        for mode in QuizMode.allCases { summary.quizAnswered[mode] = answered(mode) }
        for kind in DailyChallenge.Kind.allCases {
            let days = saved[kind]
            summary.daily[kind] = DailySummary(
                attempted: days.attempted.count,
                completed: days.completed.count,
                attemptStreak: streak(of: days.attempted, on: today),
                completionStreak: streak(of: days.completed, on: today),
                today: days.completed.contains(today) ? .completed
                    : days.lost.contains(today) ? .lost
                    : days.attempted.contains(today) ? .attempted : .notStarted
            )
        }
        return summary
    }

    /// The day is when the summary was made.
    func replace(with summary: Summary, from day: Int) {
        var new = Saved(score: summary.score)
        for (mode, count) in summary.solved where count > 0 { new.solved[mode.rawValue] = count }
        new.airports = [:]
        for mode in AirportMode.allCases {
            new.airports?[mode.rawValue] = AirportCount(
                solved: summary.airportsSolved[mode] ?? 0,
                guesses: summary.airportGuesses[mode] ?? 0
            )
        }
        new.impostor = [:]
        for mode in ImpostorMode.allCases {
            new.impostor?[mode.rawValue] = ImpostorCount(
                done: summary.impostorDone[mode] ?? 0,
                solved: summary.impostorSolved[mode] ?? 0
            )
        }
        new.quiz = [:]
        for mode in QuizMode.allCases { new.quiz?[mode.rawValue] = summary.quizAnswered[mode] ?? 0 }
        for (kind, daily) in summary.daily {
            new[kind] = DailyDays(
                attempted: Self.days(daily.attempted, streak: daily.attemptStreak, upTo: daily.today == .notStarted ? day - 1 : day),
                completed: Self.days(daily.completed, streak: daily.completionStreak, upTo: daily.today == .completed ? day : day - 1),
                lost: daily.today == .lost ? [day] : []
            )
        }
        saved = new
    }

    /// The days of the streak are known. The others only have to be counted, so they get
    /// days before 1970 with gaps, where they never touch a streak.
    private static func days(_ count: Int, streak: Int, upTo last: Int) -> Set<Int> {
        let recent = (0..<streak).map { last - $0 }
        let older = (0..<max(count - streak, 0)).map { -2 * ($0 + 1) }
        return Set(recent + older)
    }
}

// A key path can't have a default value, so these fill in what is missing.

extension Dictionary where Value == Int {
    subscript(count key: Key) -> Int {
        get { self[key] ?? 0 }
        set { self[key] = newValue }
    }
}

extension [DailyChallenge.Kind: Statistics.DailySummary] {
    subscript(of kind: DailyChallenge.Kind) -> Statistics.DailySummary {
        get { self[kind] ?? .init() }
        set { self[kind] = newValue }
    }
}
