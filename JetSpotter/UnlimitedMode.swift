import Foundation

enum UnlimitedMode: String, Codable, Identifiable {
    case easy, medium, hard, expert, airlines
    case turbopropBeginner, turbopropIntermediate, turbopropAdvanced

    var id: Self { self }

    var title: String {
        switch self {
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        case .expert: "Expert"
        case .airlines: "Airlines"
        case .turbopropBeginner: "Beginner"
        case .turbopropIntermediate: "Intermediate"
        case .turbopropAdvanced: "Advanced"
        }
    }

    var details: String {
        switch self {
        case .easy: "Easiest mode, Western manufacturers only (Boeing, Airbus & McDonnell Douglas), no sub-variants"
        case .medium: "Slightly harder, Much more manufacturers, no sub-variants"
        case .hard: "A bigger challenge, Includes airlines, still no sub-variants"
        case .expert: "Biggest challenge for experts, Includes all manufacturers, sub-variants, and airlines"
        case .airlines: "Guess the airline only!"
        case .turbopropBeginner: "Challenge yourself with basic Turboprops!"
        case .turbopropIntermediate: "Increased difficulty, also Identify the airline"
        case .turbopropAdvanced: "Can you also identify the sub-variant?"
        }
    }

    var photo: String {
        switch self {
        case .easy: "MenuEasy"
        case .medium: "MenuMedium"
        case .hard: "MenuHard"
        case .expert: "MenuExpert"
        case .airlines: "MenuAirlines"
        case .turbopropBeginner: "MenuTurboprops"
        case .turbopropIntermediate: "MenuTurbopropIntermediate"
        case .turbopropAdvanced: "MenuTurbopropAdvanced"
        }
    }

    /// The aircraft that can come up in this mode.
    var aircraft: [Aircraft] {
        switch self {
        case .easy: Aircraft.jets.filter { ["Boeing", "Airbus", "McDonnell Douglas"].contains($0.manufacturer) }
        case .airlines: Aircraft.jets.filter { !$0.airline.isEmpty }
        case .medium, .hard, .expert: Aircraft.jets
        case .turbopropBeginner, .turbopropIntermediate, .turbopropAdvanced: Aircraft.turboprops
        }
    }

    /// What players have to guess.
    var fields: [GuessField] {
        switch self {
        case .easy, .medium, .turbopropBeginner: [.manufacturer, .variant]
        case .hard, .turbopropIntermediate: [.manufacturer, .variant, .airline]
        case .expert, .turbopropAdvanced: [.manufacturer, .variant, .subvariant, .airline]
        case .airlines: [.airline]
        }
    }

    /// A win scores the guesses left times this, plus 1.
    var scoreMultiplier: Int {
        switch self {
        case .airlines: 1
        case .easy: 2
        case .medium, .turbopropBeginner: 3
        case .hard, .turbopropIntermediate: 4
        case .expert, .turbopropAdvanced: 5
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
        case .turboprops: [.turbopropBeginner, .turbopropIntermediate, .turbopropAdvanced]
        }
    }
}
