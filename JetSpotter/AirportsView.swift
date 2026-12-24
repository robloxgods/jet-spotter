import SwiftUI

struct AirportsView: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.airportsPath) {
            BannerPage(
                name: "Airports",
                photo: "MenuAirports",
                details: AppTab.airports.details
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

#Preview {
    AirportsView()
        .environment(AppNavigation())
}
