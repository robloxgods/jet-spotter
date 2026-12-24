import SwiftUI

struct TutorialView: View {
    var body: some View {
        List {
            Section("How to play") {
                step("photo", "Look at the photo", "It starts very zoomed in. Every wrong guess zooms it out a bit, and your last guess shows the whole photo.")
                step("list.bullet", "Pick your answer", "Choose from the menus, or search in them. The variants follow the manufacturer you picked, and the sub-variants follow the variant.")
                step("checkmark.circle", "Press Guess", "You have \(GuessingGame.maxGuesses) guesses for each aircraft. The button shows how many are left.")
                step("arrow.right.circle", "Go to the next one", "When the round is over, press Next Aircraft. Press the camera button to see who took the photo.")
            }

            Section("What the colors mean") {
                color(.gameGreen, "Green", "This part is right.")
                color(.black, "Black", "This part is wrong.")
                color(.gameYellow, "Yellow", "Shown in the answer row when you run out of guesses. You guessed this part right earlier.")
                color(.gameRed, "Red", "Shown in the answer row when you run out of guesses. You never guessed this part right.")
            }

            ForEach(UnlimitedCategory.allCases) { category in
                Section("\(category.title) modes") {
                    ForEach(category.modes) { mode in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.title)
                                .font(.headline)
                            Text("Guess the \(mode.fields.map { $0.rawValue.lowercased() }.formatted(.list(type: .and))).")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Minigames: Airports") {
                step("photo.on.rectangle", "Two ways to guess", "Image Guess shows a photo of an airport, and Satellite Image shows it from above. You see the whole picture right away.")
                step("magnifyingglass", "Pick an airport", "Choose one from the menu, or search for its name or code, like JFK. You can guess as often as you want.")
                step("location.north.line", "Follow the hints", "Every wrong guess shows how far away the right airport is, and an arrow points toward it. You can switch to miles in Settings.")
                step("star", "Earn points", "The first try gives 100 points. Every wrong guess takes 5 away, but you always get at least 10.")
                step("forward.fill", "Skip it", "Press the skip button to see the answer. You get no points, and your guesses on that airport are erased.")
            }

            Section("What the distance colors mean") {
                color(Color(red: 0.10, green: 0.36, blue: 0.90), "Blue", "Your guess is far away. The darker the blue, the further.")
                color(.white, "White", "Your guess is about 5,000 km (3,100 mi) away.")
                color(Color(red: 0.86, green: 0.11, blue: 0.11), "Red", "Your guess is close. The darker the red, the closer.")
                color(.gameGreen, "Green", "You found the right airport.")
            }

            Section("Minigames: \(ImpostorMode.gameTitle)") {
                step("airplane", "Look at the three planes", "Two photos show the same type of plane, but the sub-variant can be different. The third one is the Impostor, a different type that looks similar.")
                step("hand.tap", "Tap the Impostor", "You only have one try. Look at the length, engines, wings, windows and tail.")
                step("checkmark.circle", "See the answer", "The Impostor glows green with a checkmark. If you tapped another plane, that one glows red with an X. You also see which types the planes are.")
                step("star", "Earn points", "Finding the Impostor gives \(ImpostorGame.points) points. A wrong answer gives 0, but never takes any away.")
                step("square.stack", "Three modes", "Play with Jet Airliners, Turboprops, or Mixed, which has both.")
            }

            Section("Your progress") {
                step("chart.bar", "Statistics", "See your JetSpotter Rating, level, solved puzzles and daily streaks in Settings under Statistics.")
                step("arrow.up.circle", "Levels and XP", "Every point of your JetSpotter Rating is also 1 XP. You start at Level 1 and need 10 XP to reach Level 2. After that, each level needs twice as much XP as the one before: 20, then 40, then 80, and so on. The bar under your rating shows your XP in this level, and it starts from 0 again when you level up.")
                step("key", "Save Key", "This code at the bottom of Statistics holds your statistics, settings and current puzzles, apart from the open Impostor Spot question. Tap it to copy it, and keep it somewhere safe. It changes as you play, so copy a new one now and then.")
                step("arrow.counterclockwise", "Restore Data", "Enter a Save Key in Settings to bring back that save, also on another device. You need an internet connection for this. It replaces your current data, and guesses on open puzzles start over.")
                step("trash", "Erase all Data", "This resets the whole app. Copy your Save Key first if you may want your progress back.")
            }

            Section("Good to know") {
                Group {
                    Text("If a variant has no sub-variants, that menu is grayed out.")
                    Text("Some aircraft have no airline. Pick \"None\" at the top of the airline menu for those.")
                    Text("Sub-variants that look almost the same are grouped together, like the 747 -100/-200/SR.")
                    Text("There are two Daily Challenges, a jet airliner and a turboprop. You guess the manufacturer, variant and airline. Everyone gets the same aircraft, and new ones start at midnight UTC. You need an internet connection to play them.")
                    Text("Every win adds to your JetSpotter Rating. In the aircraft modes, harder modes and more guesses left give more points, and losing never takes any away.")
                    Text("Your round is saved in every mode, so you can leave and come back to it.")
                    Text("Hold the JetSpotter icon on your Home Screen to go straight to Daily or Unlimited.")
                    Text("There are JetSpotter widgets for your Home Screen, and one for your Lock Screen. The daily ones show the time until the next challenge and whether you completed it.")
                }
                .font(.subheadline)
            }
        }
        .navigationTitle(SettingsPage.tutorial.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func step(_ icon: String, _ title: String, _ details: String) -> some View {
        row(title, details) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
        }
    }

    private func color(_ color: Color, _ title: String, _ details: String) -> some View {
        row(title, details) {
            RoundedRectangle(cornerRadius: 6)
                .fill(color)
                .strokeBorder(Color(white: 0.5).opacity(0.5), lineWidth: 1)
                .frame(width: 32, height: 24)
        }
    }

    private func row(_ title: String, _ details: String, @ViewBuilder icon: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 14) {
            icon()
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { TutorialView() }
}
