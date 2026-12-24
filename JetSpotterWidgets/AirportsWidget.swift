import SwiftUI
import WidgetKit

/// The two airport modes. The space around them opens the Minigames page.
struct AirportsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "Airports",
            provider: PhotoProvider(size: CGSize(width: 160, height: 60), refresh: .never) {
                AirportMode.allCases.map(\.photo)
            }
        ) { entry in
            VStack(alignment: .leading, spacing: 7) {
                Text("Airports".translated)
                    .font(.headline)
                    .padding(.leading, 4)
                ForEach(Array(zip(AirportMode.allCases, entry.photos)), id: \.0) { mode, photo in
                    Button(intent: OpenPlaceIntent(mode == .image ? .airportImage : .airportSatellite)) {
                        ModeLabel(title: mode.title, photo: photo)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .widgetURL(AppPlace.minigames.link)
            .widgetBackground()
        }
        .configurationDisplayName("Airports".translated)
        .description("Guess an airport from a picture or from above.".translated)
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

private struct ModeLabel: View {
    let title: String
    let photo: UIImage

    var body: some View {
        WidgetPhoto(photo: photo)
            .overlay(alignment: .bottomLeading) {
                Text(title)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                    }
            }
            .clipShape(.rect(cornerRadius: 11))
            .contentShape(.rect)
    }
}
