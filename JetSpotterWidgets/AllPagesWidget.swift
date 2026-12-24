import SwiftUI
import WidgetKit

/// A long button for every page of the app, apart from Settings.
struct AllPagesWidget: Widget {
    private static let pages: [(tab: AppTab, place: AppPlace)] = [
        (.home, .home), (.daily, .daily), (.unlimited, .unlimited), (.minigames, .minigames),
    ]

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "AllPages",
            provider: PhotoProvider(size: CGSize(width: 110, height: 76), refresh: .everyHour) {
                let planes = (Aircraft.jets + Aircraft.turboprops).shuffled().prefix(3).map(\.photoName)
                let airport = Airport.all.filter { $0.hasPhoto(for: .image) }.randomElement()
                return planes + [airport?.photoName(for: .image)].compactMap(\.self)
            }
        ) { entry in
            VStack(spacing: 8) {
                ForEach(Array(zip(Self.pages, entry.photos)), id: \.0.tab) { page, photo in
                    Link(destination: page.place.link) {
                        PageLabel(tab: page.tab, photo: photo)
                    }
                }
            }
            .padding(12)
            .widgetBackground()
        }
        .configurationDisplayName("All Pages".translated)
        .description("Go straight to Home, Daily, Unlimited or Minigames.".translated)
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

private struct PageLabel: View {
    let tab: AppTab
    let photo: UIImage

    var body: some View {
        HStack(spacing: 12) {
            WidgetPhoto(photo: photo)
                .frame(width: 104)
            VStack(alignment: .leading, spacing: 2) {
                Text(tab.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(tab.details)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, 10)
        }
        .frame(maxHeight: .infinity)
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 14))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
