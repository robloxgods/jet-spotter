import Foundation

enum UnlimitedMode: String, Codable, Identifiable {
    case easy, medium, hard, expert, airlines
    case turbopropBeginner, turbopropIntermediate, turbopropAdvanced

    var id: Self { self }

    var title: String {
        switch self {
        case .easy: "Easy".translated
        case .medium: "Medium".translated
        case .hard: "Hard".translated
        case .expert: "Expert".translated
        case .airlines: "Airlines".translated
        case .turbopropBeginner: "Beginner".translated
        case .turbopropIntermediate: "Intermediate".translated
        case .turbopropAdvanced: "Advanced".translated
        }
    }

    var details: String {
        switch self {
        case .easy:
            "Easiest mode, Western manufacturers only (%@, %@ & %@), no sub-variants"
                .translated(with: "Boeing".manufacturerName, "Airbus".manufacturerName, "McDonnell Douglas".manufacturerName)
        case .medium: "Slightly harder, Much more manufacturers, no sub-variants".translated
        case .hard: "A bigger challenge, Includes airlines, still no sub-variants".translated
        case .expert: "Biggest challenge for experts, Includes all manufacturers, sub-variants, and airlines".translated
        case .airlines: "Guess the airline only!".translated
        case .turbopropBeginner: "Challenge yourself with basic Turboprops!".translated
        case .turbopropIntermediate: "Increased difficulty, also Identify the airline".translated
        case .turbopropAdvanced: "Can you also identify the sub-variant?".translated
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
        case .jets: "Jet Airliners".translated
        case .turboprops: "Turboprop Airliners".translated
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
