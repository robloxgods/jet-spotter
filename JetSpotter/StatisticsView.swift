import SwiftUI

struct StatisticsView: View {
    private let statistics = Statistics.shared

    var body: some View {
        List {
            Section {
                row("Score", statistics.score)
                    .font(.title3.bold())
            }

            Section {
                ForEach(UnlimitedCategory.allCases.flatMap(\.modes).filter(\.isAvailable)) { mode in
                    row(mode.title, statistics.solved(mode))
                }
                row("Total JetSpotter puzzles", statistics.totalSolved)
                    .bold()
            } header: {
                Text("Puzzles done")
            } footer: {
                Text("The total includes completed daily challenges.")
            }

            Section("Daily Challenge") {
                row("Total attempted", statistics.dailyAttempted)
                row("Total completed", statistics.dailyCompleted)
                row("Completion streak", statistics.completionStreak())
                row("Attempt streak", statistics.attemptStreak())
            }
        }
        .navigationTitle(SettingsPage.statistics.rawValue)
        .navigationBarTitleDisplayMode(.inline)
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
