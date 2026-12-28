import SwiftUI
import UIKit

struct TodayInAviationView: View {
    @State private var today = Date.now
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Only iPhones are this low, and only in landscape.
    private var isLow: Bool { verticalSizeClass == .compact }

    var body: some View {
        let event = HistoryEvent.on(today)
        ScrollView {
            Group {
                if isLow, let photo = event.photo {
                    HStack(alignment: .top, spacing: 20) {
                        EventPhoto(photo: photo)
                            .frame(maxWidth: .infinity)
                        VStack(spacing: 20) {
                            EventDate(text: event.dateText)
                            EventText(text: event.fullText)
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(spacing: 20) {
                        EventDate(text: event.dateText)
                        if let photo = event.photo { EventPhoto(photo: photo) }
                        EventText(text: event.fullText)
                    }
                    .frame(maxWidth: 640)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(.systemBackground))
        .navigationTitle(TodayInAviation.title)
        .navigationBarTitleDisplayMode(.inline)
        // Sent at midnight and when the time zone changes, or once the app is open again after that.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .now
        }
        .onAppear { today = .now }
    }
}

/// Looks like the names on the main banners.
private struct EventDate: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.largeTitle, weight: .black))
            .scaleEffect(1.25)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            // Leaves room for the larger scale.
            .padding(.horizontal, 44)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 22))
            .accessibilityAddTraits(.isHeader)
    }
}

private struct EventPhoto: View {
    let photo: HistoryEvent.Photo

    var body: some View {
        VStack(spacing: 6) {
            Image(photo.name)
                .resizable()
                .scaledToFit()
                .clipShape(.rect(cornerRadius: 22))
                .accessibilityLabel(photo.title)
                .opensFullScreen(ZoomablePhoto(name: photo.name, label: photo.title, source: photo.source))
            HStack {
                Text(photo.caption)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                PhotoCreditButton(source: photo.source)
            }
            .padding(.leading, 4)
        }
    }
}

private struct EventText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }
}

#Preview {
    NavigationStack { TodayInAviationView() }
        .environment(AppNavigation())
}
