import SwiftUI

/// The parts of the Minigames page.
enum Minigame {
    case airports, impostorSpot, quizzes, soundboard, todayInAviation
}

struct MinigamesView: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.minigamesPath) {
            ScrollViewReader { scroll in
                BannerPage(
                    name: AppTab.minigames.title,
                    photo: "MenuMinigames",
                    details: AppTab.minigames.details
                ) {
                    VStack(spacing: 28) {
                        DropDownSection(photo: "MenuAirports", title: "Airports".translated, details: "Can you guess the airport?".translated) {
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
                        .id(Minigame.impostorSpot)
                        // A random photo of a jet airliner, like the ones of the modes.
                        DropDownSection(
                            photo: "Jet, Boeing 737-300, Boeing, 737, -300, US Airways",
                            title: QuizMode.gameTitle,
                            details: QuizMode.details
                        ) {
                            ForEach(QuizMode.allCases) { mode in
                                card(for: .quiz(mode), photo: mode.photo, title: mode.title, details: mode.details)
                            }
                        }
                        .id(Minigame.quizzes)
                        card(
                            for: .soundboard,
                            photo: "Jet, Boeing 707-120, Boeing, 707, -120, Qantas",
                            title: Soundboard.title,
                            details: Soundboard.details
                        )
                        .id(Minigame.soundboard)
                        // Another random photo of a jet airliner.
                        card(
                            for: .todayInAviation,
                            photo: "Jet, Embraer E195-E2, Embraer, E195, -E2, KLM Cityhopper",
                            title: TodayInAviation.title,
                            details: TodayInAviation.details
                        )
                        .id(Minigame.todayInAviation)
                    }
                    .frame(maxWidth: 640)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
                .task(id: navigation.minigamesTarget) { await showTarget(with: scroll) }
            }
            .navigationDestination(for: AppPage.self, destination: \.view)
        }
    }

    /// Scrolls to the part a Home button asked for.
    private func showTarget(with scroll: ScrollViewProxy) async {
        guard let target = navigation.minigamesTarget else { return }
        // The page may have only just opened, so its layout has to settle first.
        try? await Task.sleep(for: .milliseconds(150))
        guard !Task.isCancelled else { return }
        withAnimation {
            switch target {
            case .airports: scroll.scrollTo(BannerPageTop(), anchor: .top)
            case .impostorSpot, .quizzes, .soundboard, .todayInAviation: scroll.scrollTo(target, anchor: .top)
            }
        }
        navigation.minigamesTarget = nil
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
