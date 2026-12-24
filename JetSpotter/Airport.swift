import Foundation

/// One entry of airports.json.
struct Airport: Decodable, Identifiable, Sendable {
    let id: Int
    /// The airport's name.
    let location: String
    let longitude: Double
    let latitude: Double
    let country: String
    let city: String
    let iata: String

    static let all: [Airport] = {
        guard let url = Bundle.main.url(forResource: "airports", withExtension: "json") else {
            fatalError("airports.json is missing from the app")
        }
        do {
            return try JSONDecoder().decode([Airport].self, from: Data(contentsOf: url))
        } catch {
            fatalError("airports.json could not be read: \(error)")
        }
    }()
}
