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

            Section("Good to know") {
                Text("If a variant has no sub-variants, that menu is grayed out.")
                Text("Some aircraft have no airline. Pick \"None\" at the top of the airline menu for those.")
                Text("Sub-variants that look almost the same are grouped together, like the 747 -100/-200/SR.")
                Text("There are two Daily Challenges, a jet airliner and a turboprop. You guess the manufacturer, variant and airline. Everyone gets the same aircraft, and new ones start at midnight UTC.")
                Text("Every win adds to your score. Harder modes and more guesses left give more points, and losing never takes any away.")
                Text("Your round is saved in every mode, so you can leave and come back to it.")
            }
            .font(.subheadline)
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
