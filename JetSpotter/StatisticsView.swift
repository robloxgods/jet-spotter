import SwiftUI

struct StatisticsView: View {
    private let statistics = Statistics.shared

    var body: some View {
        List {
            Section {
                row("Your JetSpotter Rating", statistics.score)
                    .font(.title3.bold())
            }

            ForEach(UnlimitedCategory.allCases) { category in
                Section("Puzzles done: \(category.title)") {
                    ForEach(category.modes) { mode in
                        row(mode.title, statistics.solved(mode))
                    }
                }
            }

            Section("Puzzles done: Airports") {
                ForEach(AirportMode.allCases) { mode in
                    row(mode.title, statistics.solved(mode))
                }
                DisclosureGroup {
                    ForEach(AirportMode.allCases) { mode in
                        row(mode.title, statistics.guesses(in: mode))
                    }
                } label: {
                    row("Total guesses", statistics.totalAirportGuesses)
                }
            }

            Section(ImpostorMode.gameTitle) {
                ForEach(ImpostorMode.allCases) { mode in
                    row(mode.title, statistics.done(mode))
                }
                row("Total Impostor Spot challenges done", statistics.totalImpostorDone)
            }

            Section {
                row("Total JetSpotter puzzles", statistics.totalSolved)
                    .bold()
            } footer: {
                Text("The total includes completed daily challenges, and the Impostor Spot challenges where you found the Impostor.")
            }

            ForEach(DailyChallenge.Kind.allCases) { kind in
                Section(kind.title) {
                    row("Total attempted", statistics.dailyAttempted(kind))
                    row("Total completed", statistics.dailyCompleted(kind))
                    row("Completion streak", statistics.completionStreak(kind))
                    row("Attempt streak", statistics.attemptStreak(kind))
                }
            }

            Section("User Information") {
                LabeledContent("User ID") {
                    // Small enough that the whole ID fits next to its name on an iPhone.
                    Text(UserID.value)
                        .font(.caption.monospaced())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .copyMenu(for: UserID.value)

                saveKey
            }
        }
        .navigationTitle(SettingsPage.statistics.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var saveKey: some View {
        let key = SaveKey.current
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text("Save Key")
                InfoButton(
                    title: "Save Key",
                    info: "Your save key saves your current data and constantly updates. We recommend keeping this safe."
                )
            }
            // Two lines of the same length. Copying gives it in one piece.
            Text("\(key.prefix(SaveKey.length / 2))\n\(key.suffix(SaveKey.length / 2))")
                .font(.footnote.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
                .copyMenu(for: key)
        }
    }

    private func row(_ title: String, _ value: Int) -> some View {
        LabeledContent(title) {
            Text(value, format: .number)
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
    }
}

#Preview {
    NavigationStack { StatisticsView() }
}
