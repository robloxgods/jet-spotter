import SwiftUI

struct StatisticsView: View {
    private let statistics = Statistics.shared

    var body: some View {
        List {
            Section {
                row("Score", statistics.score)
                    .font(.title3.bold())
            }

            ForEach(UnlimitedCategory.allCases) { category in
                Section("Puzzles done: \(category.title)") {
                    ForEach(category.modes) { mode in
                        row(mode.title, statistics.solved(mode))
                    }
                }
            }

            Section {
                row("Total JetSpotter puzzles", statistics.totalSolved)
                    .bold()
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
