import SwiftUI

struct HomeView: View {
    // Nothing opens from here directly, but every tab needs the same path type. See `AppPage`.
    @State private var path: [AppPage] = []

    var body: some View {
        NavigationStack(path: $path) {
            BannerPage(
                name: AppTab.home.title,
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

/// Apart from the turboprop, the Concorde and the 747SP, the photos are random picks from the aircraft photos
/// that no banner or other button uses.
private struct HomeButtons: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        VStack(spacing: 20) {
            HomeButton(
                photo: "Jet, Boeing 767-300ER, Boeing, 767, -300ER, Austrian Airlines",
                title: "Daily Challenge".translated,
                details: "Play the daily challenge! One jet airliner, and one turboprop a day, resets at midnight UTC".translated
            ) { navigation.open(.daily) }

            DropDownSection(
                photo: "Jet, Boeing 777-200, Boeing, 777, -200, All Nippon Airways",
                title: "Unlimited Mode".translated,
                details: "Play challenges with no limit!".translated
            ) {
                HomeButton(
                    photo: "Jet, Airbus A340-300, Airbus, A340, -300, Lufthansa",
                    title: "Jet Airliner Guess".translated,
                    details: "Challenge your knowledge with Jet Airliners!".translated
                ) { navigation.openUnlimited(at: .jets) }

                HomeButton(
                    photo: "MenuHomeTurboprop",
                    title: "Turboprop Guess".translated,
                    details: "Challenge your knowledge with Turboprops!".translated
                ) { navigation.openUnlimited(at: .turboprops) }
            }

            HomeButton(
                photo: "Jet, Boeing 707-420, Boeing, 707, -420, BOAC",
                title: "Airport Guess".translated,
                details: "Go beyond planes! Guess airports!".translated
            ) { navigation.openMinigames(at: .airports) }

            HomeButton(
                photo: "Jet, British Aircraft Corporation Concorde, British Aircraft Corporation, Concorde, none, British Airways",
                title: ImpostorMode.gameTitle,
                details: ImpostorMode.question
            ) { navigation.openMinigames(at: .impostorSpot) }

            HomeButton(
                photo: "Turboprop, De Havilland Canada Dash 8-300, De Havilland Canada, Dash 8, -300, LIAT",
                title: QuizMode.gameTitle,
                details: QuizMode.details
            ) { navigation.openMinigames(at: .quizzes) }

            HomeButton(
                photo: "Jet, Boeing 747SP, Boeing, 747, SP, Pan Am",
                title: Soundboard.title,
                details: Soundboard.details
            ) { navigation.openMinigames(at: .soundboard) }

            HomeButton(
                photo: "Turboprop, Hawker Siddeley HS 748, Hawker Siddeley, HS 748, none, British Airways",
                title: TodayInAviation.title,
                details: TodayInAviation.details
            ) { navigation.openMinigames(at: .todayInAviation) }

            HomeButton(
                photo: "Jet, Airbus A319, Airbus, A319, none, easyJet",
                title: "How to Play".translated,
                details: "Take a quick tutorial on how to play!".translated
            ) { navigation.openTutorial() }

            HomeButton(
                photo: "Jet, McDonnell Douglas DC-9-30, McDonnell Douglas, DC-9, -30, Air Canada",
                title: AppTab.settings.title,
                details: "Configure settings and appearance!".translated
            ) { navigation.open(.settings) }

            HomeButton(
                photo: "Turboprop, Vickers Viscount 800, Vickers, Viscount, -800, British Midland",
                title: SettingsPage.imageCredit.title,
                details: "View image credits for all our images".translated
            ) { navigation.openImageCredit() }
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
