import Foundation

/// How the challenges of a day went, for the widgets.
struct DailyProgress: Codable, Equatable {
    enum Result: String, Codable {
        case notCompleted, completed, outOfGuesses
    }

    let day: Int
    let jets: Result
    let turboprops: Result

    /// Every day starts with nothing completed.
    func result(of challenge: DailyChallenge) -> Result {
        guard challenge.day == day else { return .notCompleted }
        return switch challenge.kind {
        case .jets: jets
        case .turboprops: turboprops
        }
    }

    /// Whether both challenges are over, no matter how they went.
    func isFinished(on day: Int) -> Bool {
        DailyChallenge.Kind.allCases.allSatisfy { result(of: DailyChallenge(kind: $0, day: day)) != .notCompleted }
    }

    // MARK: Sharing

    private static let item = WidgetItem<DailyProgress>(name: "DailyProgress")

    /// Nil if the app was never opened, or if it can't share this.
    static var shared: DailyProgress? { item.value }

    func share() { Self.item.save(self) }
}

extension DailyProgress {
    static let lockScreenWidgetName = "DailyLockScreen"
}

extension DailyChallenge.Kind {
    /// Tells iOS which widgets to update.
    var widgetName: String { "Daily.\(rawValue)" }
}
