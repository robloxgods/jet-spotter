import SwiftUI

struct MinigamesView: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.minigamesPath) {
            BannerPage(
                name: AppTab.minigames.title,
                photo: "MenuMinigames",
                details: AppTab.minigames.details
            ) {
                VStack(spacing: 28) {
                    DropDownSection(photo: "MenuAirports", title: "Airports", details: "Can you guess the airport?") {
                        ForEach(AirportMode.allCases) { mode in
                            card(for: .airport(mode), photo: mode.photo, title: mode.title, details: mode.details)
                        }
                    }
                    // A bit wider than the other photos, so the whole plane fits.
                    DropDownSection(
                        photo: "MenuImpostor",
                        title: ImpostorMode.gameTitle,
                        details: ImpostorMode.question,
                        photoAspectRatio: 2.25
                    ) {
                        ForEach(ImpostorMode.allCases) { mode in
                            card(for: .impostor(mode), photo: mode.photo, title: mode.title, details: mode.details)
                        }
                    }
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .navigationDestination(for: AppPage.self, destination: \.view)
        }
    }

    private func card(for page: AppPage, photo: String, title: String, details: String) -> some View {
        NavigationLink(value: page) {
            ModeCard(photo: photo, title: title, details: details)
        }
        .buttonStyle(PressableCardStyle())
    }
}

#Preview {
    MinigamesView()
        .environment(AppNavigation())
}
