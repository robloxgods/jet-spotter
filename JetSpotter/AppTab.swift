import Foundation

enum AppTab: String, CaseIterable, Codable, Identifiable {
    case home = "Home"
    case daily = "Daily"
    case unlimited = "Unlimited"
    /// Still saved under its old name, so a page saved by an older version opens.
    case minigames = "Airports"
    case settings = "Settings"

    var id: Self { self }

    var title: String { (self == .minigames ? "Minigames" : rawValue).translated }

    var icon: String {
        switch self {
        case .home: "house"
        case .daily: "calendar"
        case .unlimited: "infinity"
        case .minigames: "airplane.departure"
        case .settings: "gearshape"
        }
    }

    /// The text under the title on its page, and in the widget with all pages.
    var details: String {
        switch self {
        case .home: "Welcome to JetSpotter, the plane spotting guessing game!".translated
        case .daily: "Come back every day for new aircraft to guess!".translated
        case .unlimited: "Go through any amount of aircraft to practice your skills!".translated
        case .minigames: "Play challenges, guess airports, and more!".translated
        case .settings: "Configure settings and appearance!".translated
        }
    }
}
