import Foundation

/// One entry of aircraft.json or turboprops.json.
struct Aircraft: Decodable, Identifiable, Sendable {
    struct Photo: Decodable, Sendable {
        let name: String
    }

    struct Source: Decodable, Sendable {
        let website: String
        let url: String
        let author: String
        let license: String
        let licenseUrl: String
        /// What was changed, for photos that were edited for the app.
        let changes: String?
    }

    let id: Int
    let type: String
    let image: Photo
    let manufacturer: String
    let variant: String
    let subvariant: String
    let airline: String
    let source: Source

    /// The photo's name in the asset catalog. Blank parts are written as "none".
    /// Xcode stores accented letters such as "í" in decomposed form, so the name has to match that.
    var photoName: String {
        [type, image.name, manufacturer, variant, subvariant, airline]
            .map { $0.isEmpty ? "none" : $0 }
            .joined(separator: ", ")
            .decomposedStringWithCanonicalMapping
    }

    /// The daily challenge is picked from this list, so adding to it changes every upcoming day.
    static let jets = load("aircraft")
    /// Kept apart from the jets, so they never come up in the daily challenge.
    static let turboprops = load("turboprops")

    private static func load(_ file: String) -> [Aircraft] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "json") else {
            fatalError("\(file).json is missing from the app")
        }
        do {
            return try JSONDecoder().decode([Aircraft].self, from: Data(contentsOf: url))
        } catch {
            fatalError("\(file).json could not be read: \(error)")
        }
    }
}
