/// The pages that open from Settings.
enum SettingsPage: String, CaseIterable, Codable, Identifiable {
    case tutorial = "Tutorial"
    case statistics = "Statistics"
    case appInfo = "App Info"
    case coffee = "Buy me a coffee"
    case imageCredit = "Image Credit"
    case terms = "Terms of Service"
    case privacy = "Privacy Policy"

    static let information: [SettingsPage] = [.tutorial, .statistics, .appInfo]
    static let support: [SettingsPage] = [.coffee]
    static let helpAndLegal: [SettingsPage] = [.imageCredit, .terms, .privacy]

    var id: Self { self }

    var title: String { rawValue.translated }

    var icon: String {
        switch self {
        case .tutorial: "questionmark.circle"
        case .statistics: "chart.bar"
        case .appInfo: "info.circle"
        case .coffee: "cup.and.saucer"
        case .imageCredit: "photo"
        case .terms: "doc.text"
        case .privacy: "hand.raised"
        }
    }
}
