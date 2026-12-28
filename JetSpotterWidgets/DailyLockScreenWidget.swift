import SwiftUI
import WidgetKit

/// The app icon and both daily challenges together, for the Lock Screen. Opens the Daily page.
struct DailyLockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: DailyProgress.lockScreenWidgetName, provider: DailyStatusProvider()) { entry in
            DailyStatusView(entry: entry)
                .widgetURL(AppPlace.daily.link)
                .containerBackground(.clear, for: .widget)
                .widgetLanguage()
        }
        .configurationDisplayName("Daily".translated)
        .description("The time until the next challenges, and whether you finished today's.".translated)
        .supportedFamilies([.accessoryRectangular])
        .contentMarginsDisabled()
    }
}

private struct DailyStatusEntry: TimelineEntry {
    let date: Date
    /// Whether both challenges are over, won or lost.
    let isFinished: Bool

    var nextChallenge: Date { DailyChallenge.end(of: DailyChallenge.day(at: date)) }
}

private struct DailyStatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyStatusEntry { entry(at: .now) }

    func getSnapshot(in context: Context, completion: @escaping (DailyStatusEntry) -> Void) {
        completion(entry(at: .now))
    }

    /// Today and tomorrow, so it changes exactly at midnight UTC.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyStatusEntry>) -> Void) {
        let tomorrow = DailyChallenge.end(of: DailyChallenge.today)
        completion(Timeline(entries: [entry(at: .now), entry(at: tomorrow)], policy: .after(tomorrow)))
    }

    private func entry(at date: Date) -> DailyStatusEntry {
        Localizer.shared.update()
        return DailyStatusEntry(date: date, isFinished: DailyProgress.shared?.isFinished(on: DailyChallenge.day(at: date)) ?? false)
    }
}

private struct DailyStatusView: View {
    let entry: DailyStatusEntry

    var body: some View {
        // The icon has its own space around it.
        HStack(spacing: 0) {
            Image(.lockScreenIcon)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text("Daily".translated)
                    .font(.headline)
                    .lineLimit(1)
                HStack(spacing: 3) {
                    Image(systemName: entry.isFinished ? "checkmark.circle.fill" : "info.circle")
                    Text(entry.isFinished ? "Challenge Completed!".translated : "Challenge Available!".translated)
                        .lineLimit(2)
                        // Without this, iOS cuts it off after the first line.
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.caption2)
                HStack(spacing: 3) {
                    Image(systemName: "stopwatch")
                    Text(timerInterval: entry.date...entry.nextChallenge, countsDown: true)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .font(.caption2.weight(.semibold))
            }
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .padding(.trailing, 4)
    }
}
