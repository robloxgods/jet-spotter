import Foundation

/// The page with something that happened on this day in aviation history.
enum TodayInAviation {
    static var title: String { "Today in Aviation".translated }
    static var details: String { "See what happened on this day in aviation history!".translated }
}

/// One entry of today_in_aviation.json. There is one for every day of the year, including February 29.
struct HistoryEvent: Decodable, Sendable {
    /// A photo from the guessing games that fits the event.
    struct Photo {
        let name: String
        /// What is in it, in the language of the app.
        let title: String
        /// The same, but it says so if the photo is only related to the event.
        let caption: String
        let source: Aircraft.Source
    }

    let month: Int
    let day: Int
    let year: Int
    private let text: String
    private let notification: String
    /// The id of the photo.
    private let aircraft: Int?
    /// The code of an airport, if the photo shows that instead.
    private let airport: String?
    /// Whether the photo shows neither the same type of plane nor the same airline or airport, but only something
    /// that fits, such as another plane of the same maker or an airport nearby.
    private let related: Bool?

    var fullText: String { Localizer.shared.translate(text, in: .history) }
    var notificationText: String { Localizer.shared.translate(notification, in: .history) }

    /// Such as "Jan 22, 1970".
    var dateText: String { date.formatted(style.month(.abbreviated).day().year()) }
    /// Such as "January 22".
    var dayText: String { date.formatted(style.month(.wide).day()) }

    var photo: Photo? {
        if let aircraft = (Aircraft.jets + Aircraft.turboprops).first(where: { $0.id == aircraft }) {
            return photo(name: aircraft.photoName, title: aircraft.titleWithAirline, source: aircraft.source)
        }
        if let airport = Airport.all.first(where: { $0.iata == airport }) {
            // Not every airport has both kinds of images.
            for mode in [AirportMode.image, .satellite] {
                guard let source = airport.source(for: mode) else { continue }
                return photo(name: airport.photoName(for: mode), title: airport.titleAndCode, source: source)
            }
        }
        return nil
    }

    private func photo(name: String, title: String, source: Aircraft.Source) -> Photo {
        let caption = related == true ? "Related: %@".translated(with: title) : title
        return Photo(name: name, title: title, caption: caption, source: source)
    }

    private var date: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }

    private var style: Date.FormatStyle {
        Date.FormatStyle(locale: Localizer.shared.locale, calendar: Self.calendar, timeZone: .gmt)
    }

    /// The same on every device, also if it uses another kind of calendar.
    private static let calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    static let all: [HistoryEvent] = {
        guard let url = Bundle.app.url(forResource: "today_in_aviation", withExtension: "json") else {
            fatalError("today_in_aviation.json is missing from the app")
        }
        do {
            return try JSONDecoder().decode([HistoryEvent].self, from: Data(contentsOf: url))
        } catch {
            fatalError("today_in_aviation.json could not be read: \(error)")
        }
    }()

    /// The event of a day, by the device's own date.
    static func on(_ date: Date, timeZone: TimeZone = .current) -> HistoryEvent {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let today = calendar.dateComponents([.month, .day], from: date)
        guard let event = all.first(where: { $0.month == today.month && $0.day == today.day }) else {
            fatalError("today_in_aviation.json has no event for this day")
        }
        return event
    }
}
