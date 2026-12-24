import Foundation

enum AppTab: String, CaseIterable, Codable, Identifiable {
    case home = "Home"
    case daily = "Daily"
    case unlimited = "Unlimited"
    case airports = "Airports"
    case settings = "Settings"

    var id: Self { self }

    var icon: String {
        switch self {
        case .home: "house"
        case .daily: "calendar"
        case .unlimited: "infinity"
        case .airports: "airplane.departure"
        case .settings: "gearshape"
        }
    }

    /// The text under the title on its page, and in the widget with all pages.
    var details: String {
        switch self {
        case .home: "Welcome to JetSpotter, the plane spotting guessing game!"
        case .daily: "Come back every day for new aircraft to guess!"
        case .unlimited: "Go through any amount of aircraft to practice your skills!"
        case .airports: "Can you guess the airport?"
        case .settings: "Configure settings and appearance!"
        }
    }
}
