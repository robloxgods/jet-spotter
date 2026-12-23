import Foundation

/// One entry of aircraft.json.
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

    static let all: [Aircraft] = {
        guard let url = Bundle.main.url(forResource: "aircraft", withExtension: "json") else {
            fatalError("aircraft.json is missing from the app")
        }
        do {
            return try JSONDecoder().decode([Aircraft].self, from: Data(contentsOf: url))
        } catch {
            fatalError("aircraft.json could not be read: \(error)")
        }
    }()
}
