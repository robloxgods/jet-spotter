import SwiftUI

/// The airport modes. Neither is made yet, so both are grayed out.
enum AirportMode: String, CaseIterable, Identifiable {
    case image, satellite

    var id: Self { self }

    var title: String {
        switch self {
        case .image: "Image Guess"
        case .satellite: "Satellite Image"
        }
    }

    var details: String {
        switch self {
        case .image: "Guess the airport from a picture!"
        case .satellite: "Guess the airport from the satellite view!"
        }
    }

    var photo: String {
        switch self {
        case .image: "MenuAirportImage"
        case .satellite: "MenuAirportSatellite"
        }
    }
}

struct AirportsView: View {
    // Nothing opens from here yet, but every tab needs the same path type. See `AppPage`.
    @State private var path: [AppPage] = []

    var body: some View {
        NavigationStack(path: $path) {
            BannerPage(
                name: "Airports",
                photo: "MenuAirports",
                details: "Can you guess the airport from Satellite view?"
            ) {
                VStack(spacing: 14) {
                    ForEach(AirportMode.allCases) { mode in
                        Button {} label: {
                            ModeCard(photo: mode.photo, title: mode.title, details: mode.details, isAvailable: false)
                        }
                        .buttonStyle(PressableCardStyle())
                        .disabled(true)
                    }
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 30)
                .padding(.bottom, 32)
            }
        }
    }
}

#Preview {
    AirportsView()
}
