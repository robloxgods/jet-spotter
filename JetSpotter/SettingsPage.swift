/// The pages that open from Settings.
enum SettingsPage: String, CaseIterable, Codable, Identifiable {
    case tutorial = "Tutorial"
    case imageCredit = "Image Credit"
    case terms = "Terms of Service"
    case privacy = "Privacy Policy"

    var id: Self { self }

    var icon: String {
        switch self {
        case .tutorial: "questionmark.circle"
        case .imageCredit: "photo"
        case .terms: "doc.text"
        case .privacy: "hand.raised"
        }
    }
}
