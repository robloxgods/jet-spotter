import SwiftUI

extension GuessingGame {
    /// The text to share after completing a daily challenge. Nil until then, or after running out of guesses.
    var shareText: String? {
        guard let challenge, outcome == .won else { return nil }
        let grid = guesses.indices.map { row in
            fields.map { box(row: row, $0).color == .correct ? "🟩" : "⬛" }.joined(separator: " ")
        }
        return ([
            "I completed today's JetSpotter challenge".translated,
            "for %@ on %@!".translated(with: challenge.kind.name, challenge.dateText),
        ] + grid + [
            "Guesses used: %@".translated(with: "\(guesses.count)/\(Self.maxGuesses)"),
            "Get JetSpotter here: %@".translated(with: "https://apps.apple.com/app/jetspotter/id6852473328"),
        ]).joined(separator: "\n")
    }
}

extension DailyChallenge.Kind {
    var name: String {
        switch self {
        case .jets: "Jet Airliner".translated
        case .turboprops: "Turboprop".translated
        }
    }
}

extension DailyChallenge {
    /// The date of the challenge in UTC, whatever the date is on this device.
    var dateText: String {
        // The middle of the day.
        let date = Self.end(of: day).addingTimeInterval(-43_200)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        if Localizer.shared.language == .english {
            return date.formatted(.verbatim(
                "\(month: .wide) \(day: .defaultDigits) \(year: .defaultDigits)",
                locale: Locale(identifier: "en_US"), timeZone: .gmt, calendar: calendar
            ))
        }
        return date.formatted(Date.FormatStyle(
            date: .long, time: .omitted, locale: Localizer.shared.locale, calendar: calendar, timeZone: .gmt
        ))
    }
}

/// Opens the share menu of iOS.
struct ShareResultButton: View {
    let text: String

    var body: some View {
        ShareLink(item: text) {
            Label("Share Result".translated, systemImage: "square.and.arrow.up")
        }
        .buttonStyle(GameButtonStyle())
    }
}
