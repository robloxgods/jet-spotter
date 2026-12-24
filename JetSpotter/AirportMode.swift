import Foundation

enum AirportMode: String, CaseIterable, Codable, Identifiable {
    case image, satellite

    var id: Self { self }

    var title: String {
        switch self {
        case .image: "Image Guess".translated
        case .satellite: "Satellite Image".translated
        }
    }

    var details: String {
        switch self {
        case .image: "Guess the airport from a picture!".translated
        case .satellite: "Guess the airport from the satellite view!".translated
        }
    }

    var photo: String {
        switch self {
        case .image: "MenuAirportImage"
        case .satellite: "MenuAirportSatellite"
        }
    }
}
