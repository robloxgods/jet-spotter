import Foundation
import Observation
import WidgetKit

/// The languages of the app, in the order of the menu in Settings.
enum AppLanguage: String, CaseIterable, Codable, Identifiable {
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

    /// Such as "Device (English)". It is in the language of the device and not of the app, so everyone can find it.
    private static let deviceTitle: String = {
        let language = ofDevice ?? .english
        let device = language.translations?.localizedString(forKey: "Device", value: nil, table: Localizer.Table.text.rawValue)
        return "\(device ?? "Device") (\(language.title))"
    }()

    /// The one that is picked in Settings.
    static func saved(in defaults: UserDefaults = .standard) -> AppLanguage {
        defaults.string(forKey: storageKey).flatMap(AppLanguage.init) ?? .device
    }

    private static let widgetItem = WidgetItem<AppLanguage>(name: "AppLanguage")

    /// What the app told its widgets. The language of the device if it can't share this.
    static var ofWidgets: AppLanguage { widgetItem.value ?? .device }

    var id: Self { self }

    /// Every language is written in itself, so everyone can find their own.
    var title: String {
        switch self {
        case .device: Self.deviceTitle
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

    /// Nil in English, which is what the app is written in.
    var translations: Bundle? {
        guard self != .english else { return nil }
        return Bundle.app.path(forResource: rawValue, ofType: "lproj").flatMap(Bundle.init(path:))
    }

    /// Changes the language of the widgets.
    func shareWithWidgets() {
        guard self != .ofWidgets else { return }
        Self.widgetItem.save(self)
        WidgetCenter.shared.reloadAllTimelines()
    }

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
/// Pages that show translated text update when something here changes. Widgets update on more than one thread,
/// so everything changes at once and behind a lock.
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

    private struct Choices {
        var language = AppLanguage.english
        var translatesManufacturers = false
        var translatesAirlines = false
        var locale = Locale.current
        var translations: Bundle?
    }

    @ObservationIgnored private let lock = NSLock()
    @ObservationIgnored private var savedChoices = Choices()

    private var choices: Choices {
        get {
            access(keyPath: \.choices)
            return lock.withLock { savedChoices }
        }
        set {
            withMutation(keyPath: \.choices) {
                lock.withLock { savedChoices = newValue }
            }
        }
    }

    /// Never "device", but the language that it stands for.
    var language: AppLanguage { choices.language }
    var translatesManufacturers: Bool { choices.translatesManufacturers }
    var translatesAirlines: Bool { choices.translatesAirlines }
    /// For numbers, dates and the order of lists.
    var locale: Locale { choices.locale }

    init(defaults: UserDefaults = .standard) {
        update(from: defaults)
    }

    /// Call this after one of the language options changes, and before a widget updates.
    func update(from defaults: UserDefaults = .standard) {
        let choice: AppLanguage = Bundle.isWidgets ? .ofWidgets : .saved(in: defaults)
        let language = choice == .device ? AppLanguage.ofDevice ?? .english : choice

        // Keeps the region of the device, such as 1.000 or 1,000, if it uses the same language.
        var parts = Locale.Components(locale: language == .ofDevice ? .current : Locale(identifier: language.rawValue))
        // The numbers that are part of aircraft names look like this in every language.
        parts.numberingSystem = .init("latn")

        choices = Choices(
            language: language,
            translatesManufacturers: defaults.bool(forKey: Self.manufacturersKey),
            translatesAirlines: defaults.bool(forKey: Self.airlinesKey),
            locale: Locale(components: parts),
            translations: language.translations
        )
    }

    /// The same text if there is no translation.
    func translate(_ text: String, in table: Table) -> String {
        guard let translations = choices.translations else { return text }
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
