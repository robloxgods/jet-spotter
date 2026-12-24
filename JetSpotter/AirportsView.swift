import SwiftUI

enum AirportMode: String, CaseIterable, Codable, Identifiable {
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
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.airportsPath) {
            BannerPage(
                name: "Airports",
                photo: "MenuAirports",
                details: "Can you guess the airport from Satellite view?"
            ) {
                VStack(spacing: 14) {
                    ForEach(AirportMode.allCases) { mode in
                        NavigationLink(value: AppPage.airport(mode)) {
                            ModeCard(photo: mode.photo, title: mode.title, details: mode.details)
                        }
                        .buttonStyle(PressableCardStyle())
                    }
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 30)
                .padding(.bottom, 32)
            }
            .navigationDestination(for: AppPage.self, destination: \.view)
        }
    }
}

/// The page of an airport mode. The game itself isn't made yet.
struct AirportGuessView: View {
    let mode: AirportMode

    var body: some View {
        Color(.systemBackground)
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    AirportsView()
        .environment(AppNavigation())
}
