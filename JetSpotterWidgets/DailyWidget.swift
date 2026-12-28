import SwiftUI
import WidgetKit

/// One of the daily challenges, with the photo from its button on the Daily page.
struct DailyWidget: Widget {
    let challenge: DailyChallenge.Kind

    init(challenge: DailyChallenge.Kind) {
        self.challenge = challenge
    }

    init() {
        self.init(challenge: .jets)
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: challenge.widgetName, provider: DailyProvider(kind: challenge)) { entry in
            DailyWidgetView(entry: entry)
                .widgetURL((challenge == .jets ? AppPlace.dailyJets : .dailyTurboprops).link)
                .widgetBackground()
        }
        .configurationDisplayName(challenge.title)
        .description("The time until the next challenge, and whether you completed this one.".translated)
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

private struct DailyEntry: TimelineEntry {
    let date: Date
    let challenge: DailyChallenge
    let photo: UIImage
    /// Nil if the app can't share it.
    let result: DailyProgress.Result?
}

private struct DailyProvider: TimelineProvider {
    let kind: DailyChallenge.Kind

    func placeholder(in context: Context) -> DailyEntry { entry(at: .now) }

    func getSnapshot(in context: Context, completion: @escaping (DailyEntry) -> Void) {
        completion(entry(at: .now))
    }

    /// Today and tomorrow, so it changes exactly at midnight UTC.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyEntry>) -> Void) {
        let tomorrow = DailyChallenge.end(of: DailyChallenge.today)
        completion(Timeline(entries: [entry(at: .now), entry(at: tomorrow)], policy: .after(tomorrow)))
    }

    private func entry(at date: Date) -> DailyEntry {
        Localizer.shared.update()
        let challenge = DailyChallenge(kind: kind, day: DailyChallenge.day(at: date))
        let photo = challenge.buttonAircraft(in: kind.aircraft).photoName
        return DailyEntry(
            date: date,
            challenge: challenge,
            photo: .appPhoto(photo, filling: CGSize(width: 180, height: 170)),
            result: DailyProgress.shared?.result(of: challenge)
        )
    }
}

private struct DailyWidgetView: View {
    let entry: DailyEntry

    var body: some View {
        GeometryReader { space in
            HStack(spacing: 0) {
                WidgetPhoto(photo: entry.photo)
                    .frame(width: space.size.width * 0.48)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Daily Challenge".translated)
                        .font(.headline)
                    Text(entry.challenge.kind == .jets ? "Jet Airliner".translated : "Turboprop".translated)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Text("Next one in".translated)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(timerInterval: entry.date...DailyChallenge.end(of: entry.challenge.day), countsDown: true)
                        // iOS leaves out the weight and design if they are part of the font.
                        .font(.title2.monospacedDigit())
                        .fontWeight(.bold)
                        .fontDesign(.rounded)
                    Spacer(minLength: 4)
                    result
                        .font(.caption.weight(.semibold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(14)
            }
        }
    }

    @ViewBuilder
    private var result: some View {
        switch entry.result {
        case .completed:
            Label("Completed".translated, systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .outOfGuesses:
            Label("Out of guesses".translated, systemImage: "xmark.circle.fill")
                .foregroundStyle(.red)
        case .notCompleted:
            Label("Not completed".translated, systemImage: "circle")
                .foregroundStyle(.secondary)
        case nil:
            Label("Tap to play".translated, systemImage: "play.circle.fill")
                .foregroundStyle(.blue)
        }
    }
}
