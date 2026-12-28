import AppIntents
import Observation

/// The pages outside of Settings.
enum AppPlace: String, CaseIterable {
    case home
    case daily, dailyJets, dailyTurboprops
    case unlimited, easy, medium, hard, expert, airlines
    case turbopropBeginner, turbopropIntermediate, turbopropAdvanced
    /// "airports" is what widgets from older versions still open.
    case minigames = "airports", airportImage, airportSatellite
    // New ones go at the end, because Save Keys use the order.
    case impostorJets, impostorTurboprops, impostorMixed
    case quizCasual, quizThorough
    case soundboard
    case todayInAviation

    /// What a widget opens when it is tapped. iOS gives it straight to the app.
    var link: URL { URL(string: "jetspotter://\(rawValue)")! }

    init?(link: URL) {
        self.init(rawValue: link.absoluteString.replacingOccurrences(of: "jetspotter://", with: ""))
    }
}

/// A button in a widget. The smallest widgets can only have one link, but any number of buttons.
struct OpenPlaceIntent: AppIntent {
    static let title: LocalizedStringResource = "Open JetSpotter"
    static let isDiscoverable = false
    static let openAppWhenRun = true

    @Parameter(title: "Page")
    var place: String

    init() {}

    init(_ place: AppPlace) {
        self.place = place.rawValue
    }

    /// Runs in the app, not in the widget.
    @MainActor
    func perform() async throws -> some IntentResult {
        WidgetRequest.shared.place = AppPlace(rawValue: place)
        return .result()
    }
}

/// The page that a button in a widget, or a notification, asked for.
@MainActor @Observable
final class WidgetRequest {
    static let shared = WidgetRequest()

    var place: AppPlace?

    private init() {}
}
