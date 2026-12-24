import AppIntents
import SwiftUI
import WidgetKit

/// A random jet airliner. All of it opens the Unlimited page, also next to the button.
struct UnlimitedWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "Unlimited",
            provider: PhotoProvider(size: CGSize(width: 170, height: 170), refresh: .everyHour) {
                [Aircraft.jets.randomElement()?.photoName].compactMap(\.self)
            }
        ) { entry in
            WidgetPhoto(photo: entry.photos.first)
                .overlay(alignment: .bottom) {
                    Button(intent: OpenPlaceIntent(.unlimited)) {
                        Text("Guess".translated)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(.blue, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .padding(12)
                }
                .widgetURL(AppPlace.unlimited.link)
                .widgetBackground()
        }
        .configurationDisplayName("Unlimited".translated)
        .description("A new jet airliner every hour. Can you guess it?".translated)
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
