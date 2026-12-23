import Foundation

enum UnlimitedMode: String, Codable, Identifiable {
    case easy, medium, hard, expert, airlines, turboprops

    var id: Self { self }

    var title: String {
        switch self {
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        case .expert: "Expert"
        case .airlines: "Airlines"
        case .turboprops: "Turboprops"
        }
    }

    var details: String {
        switch self {
        case .easy: "Easiest mode, Western manufacturers only (Boeing, Airbus & McDonnell Douglas), no sub-variants"
        case .medium: "Slightly harder, Much more manufacturers, no sub-variants"
        case .hard: "A bigger challenge, Includes airlines, still no sub-variants"
        case .expert: "Biggest challenge for experts, Includes all manufacturers, sub-variants, and airlines"
        case .airlines: "Guess the airline only!"
        case .turboprops: "Challenge yourself with Turboprops!"
        }
    }

    var photo: String {
        switch self {
        case .easy: "MenuEasy"
        case .medium: "MenuMedium"
        case .hard: "MenuHard"
        case .expert: "MenuExpert"
        case .airlines: "MenuAirlines"
        case .turboprops: "MenuTurboprops"
        }
    }

    var isAvailable: Bool { self != .turboprops }

    /// What players have to guess.
    var fields: [GuessField] {
        switch self {
        case .easy, .medium: [.manufacturer, .variant]
        case .hard: [.manufacturer, .variant, .airline]
        case .expert: [.manufacturer, .variant, .subvariant, .airline]
        case .airlines: [.airline]
        case .turboprops: []
        }
    }

    /// A win scores the guesses left times this, plus 1.
    var scoreMultiplier: Int {
        switch self {
        case .airlines: 1
        case .easy: 2
        case .medium: 3
        case .hard: 4
        case .expert: 5
        case .turboprops: 0
        }
    }

    /// Whether an aircraft can come up in this mode.
    func includes(_ aircraft: Aircraft) -> Bool {
        switch self {
        case .easy: ["Boeing", "Airbus", "McDonnell Douglas"].contains(aircraft.manufacturer)
        case .airlines: !aircraft.airline.isEmpty
        case .medium, .hard, .expert, .turboprops: true
        }
    }
}

enum UnlimitedCategory: String, CaseIterable, Identifiable {
    case jets, turboprops

    var id: Self { self }

    var title: String {
        switch self {
        case .jets: "Jet Airliners"
        case .turboprops: "Turboprop Airliners"
        }
    }

    var photo: String {
        switch self {
        case .jets: "MenuJetBanner"
        case .turboprops: "MenuTurbopropBanner"
        }
    }

    var modes: [UnlimitedMode] {
        switch self {
        case .jets: [.easy, .medium, .hard, .expert, .airlines]
        case .turboprops: [.turboprops]
        }
    }
}
