import Foundation
import Observation

/// The languages of the app, in the order of the menu in Settings.
enum AppLanguage: String, CaseIterable, Identifiable {
    /// Whatever the device is set to, or English if the app doesn't have that.
    case device
    case english = "en"
    case french = "fr"
    case spanish = "es"
    case chinese = "zh-Hans"
    case japanese = "ja"
    case korean = "ko"
    case german = "de"
    case portuguese = "pt"
    case arabic = "ar"
    case hindi = "hi"

    static let storageKey = "appLanguage"

    /// Nil if the app doesn't have the device's language.
    static let ofDevice = Locale.preferredLanguages.first.flatMap { matching($0) }

    var id: Self { self }

    /// Every language is written in itself, so everyone can find their own.
    var title: String {
        switch self {
        case .device: "Device".translated
        case .english: "English"
        case .french: "Français"
        case .spanish: "Español"
        case .chinese: "简体中文"
        case .japanese: "日本語"
        case .korean: "한국어"
        case .german: "Deutsch"
        case .portuguese: "Português"
        case .arabic: "العربية"
        case .hindi: "हिन्दी"
        }
    }

    var isRightToLeft: Bool { self == .arabic }

    /// The region doesn't matter, so "pt-BR" is Portuguese. The script does: "zh-Hant" isn't Simplified Chinese.
    static func matching(_ identifier: String) -> AppLanguage? {
        let wanted = Locale.Language(identifier: identifier)
        return allCases.first {
            let language = Locale.Language(identifier: $0.rawValue)
            return $0 != .device && language.languageCode == wanted.languageCode && language.script == wanted.script
        }
    }
}

/// Knows the language of the app and has the translations, which are in the ".lproj" folders.
///
/// The app looks them up by itself, because iOS only changes the language of an app after closing it.
/// Pages that show translated text update when something here changes. That only happens in the app, on its
/// main thread. In widgets it stays the same, so it is safe to use anywhere there.
@Observable
final class Localizer: @unchecked Sendable {
    static let manufacturersKey = "translatesManufacturers"
    static let airlinesKey = "translatesAirlines"
    static let shared = Localizer()

    /// The lists of translations.
    enum Table: String {
        case text = "Text"
        /// Airports, cities and countries.
        case places = "Places"
        case manufacturers = "Manufacturers"
        case airlines = "Airlines"
        /// The quiz questions and their answers.
        case quiz = "Quiz"
        /// The events of Today in Aviation, and their notifications.
        case history = "History"
    }

    /// Never "device", but the language that it stands for.
    private(set) var language = AppLanguage.english
    private(set) var translatesManufacturers = false
    private(set) var translatesAirlines = false
    /// For numbers, dates and the order of lists.
    private(set) var locale = Locale.current
    /// Nil in English, which is what the app is written in.
    private var translations: Bundle?

    init(defaults: UserDefaults = .standard) {
        update(from: defaults)
    }

    /// Call this after one of the language options changes. In widgets, which can't see them, it is always
    /// the language of the device.
    func update(from defaults: UserDefaults = .standard) {
        let choice = defaults.string(forKey: AppLanguage.storageKey).flatMap(AppLanguage.init) ?? .device
        language = choice == .device ? AppLanguage.ofDevice ?? .english : choice
        translatesManufacturers = defaults.bool(forKey: Self.manufacturersKey)
        translatesAirlines = defaults.bool(forKey: Self.airlinesKey)

        // Keeps the region of the device, such as 1.000 or 1,000, if it uses the same language.
        var parts = Locale.Components(locale: language == .ofDevice ? .current : Locale(identifier: language.rawValue))
        // The numbers that are part of aircraft names look like this in every language.
        parts.numberingSystem = .init("latn")
        locale = Locale(components: parts)
        translations = Bundle.app.path(forResource: language.rawValue, ofType: "lproj").flatMap(Bundle.init(path:))
    }

    /// The same text if there is no translation.
    func translate(_ text: String, in table: Table) -> String {
        guard language != .english, let translations else { return text }
        return translations.localizedString(forKey: text, value: text, table: table.rawValue)
    }
}

extension String {
    /// This English text in the language of the app.
    var translated: String { Localizer.shared.translate(self, in: .text) }

    /// The same, with every "%@" replaced by a value.
    func translated(with values: String...) -> String { String(format: translated, arguments: values) }

    /// For the name of an airport, city or country.
    var placeName: String { Localizer.shared.translate(self, in: .places) }

    /// Only translated if "Translate Manufacturer Names" is on.
    var manufacturerName: String {
        Localizer.shared.translatesManufacturers ? Localizer.shared.translate(self, in: .manufacturers) : self
    }

    /// Only translated if "Translate Airline Names" is on.
    var airlineName: String {
        Localizer.shared.translatesAirlines ? Localizer.shared.translate(self, in: .airlines) : self
    }

    /// Always reads from left to right. In Arabic text, "-300" would become "300-" otherwise.
    var leftToRight: String {
        Localizer.shared.language.isRightToLeft && !isEmpty ? "\u{2066}\(self)\u{2069}" : self
    }
}

extension Int {
    /// Written like in the language of the app, such as "1,000" or "1.000".
    var text: String { formatted(.number.locale(Localizer.shared.locale)) }
}

extension Double {
    /// A whole number, written like in the language of the app.
    var roundedText: String {
        rounded().formatted(.number.precision(.fractionLength(0)).locale(Localizer.shared.locale))
    }
}

extension [String] {
    /// The parts of a name, such as an aircraft and its airline. Empty ones are left out.
    var joinedName: String { filter { !$0.isEmpty }.joined(separator: ", ".translated) }
}
