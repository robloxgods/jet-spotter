import Foundation

/// One entry of airports.json. Every airport has a picture for at least one of the modes.
struct Airport: Decodable, Identifiable, Sendable {
    /// Which pictures there are.
    enum ImageType: String, Decodable, Sendable {
        case ground, satellite, both
    }

    let id: Int
    /// The airport's name.
    let location: String
    let longitude: Double
    let latitude: Double
    let country: String
    let city: String
    let iata: String
    let imageType: ImageType
    let groundSource: Aircraft.Source?
    let satelliteSource: Aircraft.Source?

    /// Such as "Changi Airport (SIN)".
    var nameAndCode: String { "\(location) (\(iata))" }

    /// The same in the language of the app.
    var titleAndCode: String { "\(location.placeName) (\(iata))" }

    static let all: [Airport] = {
        guard let url = Bundle.app.url(forResource: "airports", withExtension: "json") else {
            fatalError("airports.json is missing from the app")
        }
        do {
            return try JSONDecoder().decode([Airport].self, from: Data(contentsOf: url))
        } catch {
            fatalError("airports.json could not be read: \(error)")
        }
    }()

    func hasPhoto(for mode: AirportMode) -> Bool {
        switch mode {
        case .image: imageType != .satellite
        case .satellite: imageType != .ground
        }
    }

    /// The picture's name in the asset catalog.
    func photoName(for mode: AirportMode) -> String {
        switch mode {
        case .image: "\(iata) ground"
        case .satellite: "\(iata) satellite"
        }
    }

    func source(for mode: AirportMode) -> Aircraft.Source? {
        switch mode {
        case .image: groundSource
        case .satellite: satelliteSource
        }
    }
}

// MARK: - Distance and direction

extension Airport {
    /// The shortest way over the globe.
    func kilometers(to other: Airport) -> Double {
        let (from, to) = (latitude.radians, other.latitude.radians)
        let height = sin((to - from) / 2)
        let width = sin((other.longitude - longitude).radians / 2)
        let a = height * height + cos(from) * cos(to) * width * width
        return 2 * 6371 * asin(min(1, a.squareRoot()))
    }

    /// Where the other airport is on a map. The shortest way over the globe often starts in a
    /// different direction, such as north for New York to Tokyo, which would only be confusing.
    func direction(to other: Airport) -> Direction {
        var east = (other.longitude - longitude).radians
        // The other way around the world is shorter.
        if abs(east) > .pi { east -= east > 0 ? 2 * .pi : -2 * .pi }
        let north = Self.mapHeight(other.latitude) - Self.mapHeight(latitude)
        let eighths = Int((atan2(east, north) / (.pi / 4)).rounded())
        return Direction.allCases[(eighths + 8) % 8]
    }

    private static func mapHeight(_ latitude: Double) -> Double {
        log(tan(.pi / 4 + latitude.radians / 2))
    }

    /// Clockwise, starting at the top.
    enum Direction: CaseIterable {
        case north, northeast, east, southeast, south, southwest, west, northwest

        var title: String {
            switch self {
            case .north: "north".translated
            case .northeast: "northeast".translated
            case .east: "east".translated
            case .southeast: "southeast".translated
            case .south: "south".translated
            case .southwest: "southwest".translated
            case .west: "west".translated
            case .northwest: "northwest".translated
            }
        }

        var arrow: String {
            switch self {
            case .north: "⬆️"
            case .northeast: "↗️"
            case .east: "➡️"
            case .southeast: "↘️"
            case .south: "⬇️"
            case .southwest: "↙️"
            case .west: "⬅️"
            case .northwest: "↖️"
            }
        }
    }
}

private extension Double {
    var radians: Double { self * .pi / 180 }
}
