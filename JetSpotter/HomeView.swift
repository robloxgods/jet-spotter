import SwiftUI

struct HomeView: View {
    // Nothing opens from here directly, but every tab needs the same path type. See `AppPage`.
    @State private var path: [AppPage] = []

    var body: some View {
        NavigationStack(path: $path) {
            BannerPage(
                name: "Home",
                photo: "MenuHome",
                details: AppTab.home.details
            ) {
                VStack(spacing: 24) {
                    HomeButtons()
                    HomeMessage()
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
    }
}

/// Apart from the turboprop and the Concorde, the photos are random picks from the aircraft photos
/// that no banner or other button uses.
private struct HomeButtons: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        VStack(spacing: 20) {
            HomeButton(
                photo: "Jet, Boeing 767-300ER, Boeing, 767, -300ER, Austrian Airlines",
                title: "Daily Challenge",
                details: "Play the daily challenge! One jet airliner, and one turboprop a day, resets at midnight UTC"
            ) { navigation.open(.daily) }

            DropDownSection(
                photo: "Jet, Boeing 777-200, Boeing, 777, -200, All Nippon Airways",
                title: "Unlimited Mode",
                details: "Play challenges with no limit!"
            ) {
                HomeButton(
                    photo: "Jet, Airbus A340-300, Airbus, A340, -300, Lufthansa",
                    title: "Jet Airliner Guess",
                    details: "Challenge your knowledge with Jet Airliners!"
                ) { navigation.openUnlimited(at: .jets) }

                HomeButton(
                    photo: "MenuHomeTurboprop",
                    title: "Turboprop Guess",
                    details: "Challenge your knowledge with Turboprops!"
                ) { navigation.openUnlimited(at: .turboprops) }
            }

            HomeButton(
                photo: "Jet, Boeing 707-420, Boeing, 707, -420, BOAC",
                title: "Airport Guess",
                details: "Go beyond planes! Guess airports!"
            ) { navigation.openMinigames(at: .airports) }

            HomeButton(
                photo: "Jet, British Aircraft Corporation Concorde, British Aircraft Corporation, Concorde, none, British Airways",
                title: ImpostorMode.gameTitle,
                details: ImpostorMode.question
            ) { navigation.openMinigames(at: .impostorSpot) }

            HomeButton(
                photo: "Jet, Airbus A319, Airbus, A319, none, easyJet",
                title: "How to Play",
                details: "Take a quick tutorial on how to play!"
            ) { navigation.openTutorial() }

            HomeButton(
                photo: "Jet, McDonnell Douglas DC-9-30, McDonnell Douglas, DC-9, -30, Air Canada",
                title: "Settings",
                details: "Configure settings and appearance!"
            ) { navigation.open(.settings) }
        }
    }
}

private struct HomeButton: View {
    let photo: String
    let title: String
    let details: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ModeCard(photo: photo, title: title, details: details)
        }
        .buttonStyle(PressableCardStyle())
    }
}

#Preview {
    HomeView()
        .environment(AppNavigation())
}
