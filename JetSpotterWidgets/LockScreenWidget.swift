import SwiftUI
import WidgetKit

/// The app icon for the Lock Screen. iOS gives it the color of the clock and the other widgets.
struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LockScreen", provider: PhotoProvider(size: .zero, refresh: .never) { [] }) { _ in
            Image(.lockScreenIcon)
                .resizable()
                .scaledToFit()
                .accessibilityLabel("JetSpotter")
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("JetSpotter")
        .description("Opens JetSpotter.".translated)
        .supportedFamilies([.accessoryCircular])
        .contentMarginsDisabled()
    }
}
