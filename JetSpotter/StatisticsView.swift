import SwiftUI

struct StatisticsView: View {
    private let statistics = Statistics.shared
    @State private var filledLevelBar = 0.0

    var body: some View {
        let level = PlayerLevel(rating: statistics.score)
        List {
            Section {
                row("Your JetSpotter Rating".translated, statistics.score, \.score)
                    .font(.title3.bold())
                    .listRowSeparator(.hidden)
                LevelBar(level: level, filled: filledLevelBar)
            }

            ForEach(UnlimitedCategory.allCases) { category in
                Section("Puzzles done: %@".translated(with: category.title)) {
                    ForEach(category.modes) { mode in
                        row(mode.title, statistics.solved(mode), \.solved[count: mode])
                    }
                }
            }

            Section("Puzzles done: %@".translated(with: "Airports".translated)) {
                ForEach(AirportMode.allCases) { mode in
                    row(mode.title, statistics.solved(mode), \.airportsSolved[count: mode])
                }
                DisclosureGroup {
                    ForEach(AirportMode.allCases) { mode in
                        row(mode.title, statistics.guesses(in: mode), \.airportGuesses[count: mode])
                    }
                } label: {
                    row("Total guesses".translated, statistics.totalAirportGuesses)
                }
            }

            Section(ImpostorMode.gameTitle) {
                ForEach(ImpostorMode.allCases) { mode in
                    row(mode.title, statistics.done(mode), \.impostorDone[count: mode])
                }
                row("Total Impostor Spot challenges done".translated, statistics.totalImpostorDone)
            }

            Section(QuizMode.gameTitle) {
                DisclosureGroup {
                    ForEach(QuizMode.allCases) { mode in
                        row(mode.title, statistics.answered(mode), \.quizAnswered[count: mode])
                    }
                } label: {
                    row("Total questions answered".translated, statistics.totalAnswered)
                }
            }

            Section {
                row("Total JetSpotter puzzles".translated, statistics.totalSolved)
                    .bold()
            } footer: {
                Text("The total includes completed daily challenges, and the Impostor Spot challenges where you found the Impostor.".translated)
            }

            ForEach(DailyChallenge.Kind.allCases) { kind in
                Section(kind.title) {
                    row("Total attempted".translated, statistics.dailyAttempted(kind), \.daily[of: kind].attempted)
                    row("Total completed".translated, statistics.dailyCompleted(kind), \.daily[of: kind].completed)
                    row("Completion streak".translated, statistics.completionStreak(kind), \.daily[of: kind].completionStreak)
                    row("Attempt streak".translated, statistics.attemptStreak(kind), \.daily[of: kind].attemptStreak)
                }
            }

            Section("User Information".translated) {
                LabeledContent("User ID".translated) {
                    // Small enough that the whole ID fits next to its name on an iPhone.
                    Text(UserID.value)
                        .font(.caption.monospaced())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .copyMenu(for: UserID.value)

                saveKey
            }

            RequestSection()
        }
        .navigationTitle(SettingsPage.statistics.title)
        .navigationBarTitleDisplayMode(.inline)
        // Fills up again every time the page opens. It waits until the list has made the bar and the
        // page has slid in, since the bar would start out full otherwise.
        .task {
            try? await Task.sleep(for: .seconds(0.4))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 1)) { filledLevelBar = level.progress }
        }
        .onDisappear { filledLevelBar = 0 }
        .onChange(of: level) {
            withAnimation(.easeInOut(duration: 1)) { filledLevelBar = level.progress }
        }
    }

    private var saveKey: some View {
        let key = SaveKey.current
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text("Save Key".translated)
                InfoButton(
                    title: "Save Key".translated,
                    info: "Your save key saves your current data and constantly updates. We recommend keeping this safe.".translated
                        + "\n\n"
                        + "This key holds all your data and can be used to backup your data offline".translated
                )
            }
            // Lines of the same length. Copying gives it in one piece.
            Text(stride(from: 0, to: key.count, by: 32).map { key.dropFirst($0).prefix(32) }.joined(separator: "\n"))
                .font(.footnote.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(8)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
                .copyMenu(for: key)
        }
    }

    /// Totals of other numbers don't have a number of their own.
    private func row(_ title: String, _ value: Int, _ number: StatisticsNumber? = nil) -> some View {
        LabeledContent(title) {
            HStack(spacing: 10) {
                Text(value, format: .number)
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    // Very long numbers get smaller instead of being cut off.
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                if let number { EditButton(title: title, number: number) }
            }
        }
    }
}

#Preview {
    NavigationStack { StatisticsView() }
}
