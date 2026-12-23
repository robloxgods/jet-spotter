/// The pages that open from Settings.
enum SettingsPage: String, CaseIterable, Codable, Identifiable {
    case tutorial = "Tutorial"
    case statistics = "Statistics"
    case imageCredit = "Image Credit"
    case terms = "Terms of Service"
    case privacy = "Privacy Policy"

    static let information: [SettingsPage] = [.tutorial, .statistics]
    static let helpAndLegal: [SettingsPage] = [.imageCredit, .terms, .privacy]

    var id: Self { self }

    var icon: String {
        switch self {
        case .tutorial: "questionmark.circle"
        case .statistics: "chart.bar"
        case .imageCredit: "photo"
        case .terms: "doc.text"
        case .privacy: "hand.raised"
        }
    }
}
