import SwiftUI
import WidgetKit

struct PhotoEntry: TimelineEntry {
    let date: Date
    let photos: [UIImage]
}

/// Photos from the app, by name. iOS asks for them again if they should change.
struct PhotoProvider: TimelineProvider {
    /// The size of one photo in the widget, in points.
    let size: CGSize
    let refresh: TimelineReloadPolicy
    let names: @Sendable () -> [String]

    func placeholder(in context: Context) -> PhotoEntry { entry() }

    func getSnapshot(in context: Context, completion: @escaping (PhotoEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PhotoEntry>) -> Void) {
        completion(Timeline(entries: [entry()], policy: refresh))
    }

    private func entry() -> PhotoEntry {
        Localizer.shared.update()
        return PhotoEntry(date: .now, photos: names().map { UIImage.appPhoto($0, filling: size) })
    }
}

extension TimelineReloadPolicy {
    static var everyHour: Self { .after(.now + 3600) }
}

extension UIImage {
    private static let oneAtATime = NSLock()

    /// A small copy that fills this size. iOS closes widgets that use too much memory, so the full
    /// photos can't stay open, and widgets that update together have to take turns.
    static func appPhoto(_ name: String, filling size: CGSize) -> UIImage {
        oneAtATime.withLock {
            autoreleasepool {
                guard let photo = UIImage(named: name, in: .app, compatibleWith: nil) else { return UIImage() }
                // Sharp enough for every device.
                let scale = max(size.width / photo.size.width, size.height / photo.size.height) * 3
                let small = CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
                return photo.preparingThumbnail(of: small) ?? UIImage()
            }
        }
    }
}

/// Fills the space it gets.
struct WidgetPhoto: View {
    let photo: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        // Tinted Home Screens would turn it into one plain color.
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill()
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

extension View {
    func widgetBackground() -> some View {
        containerBackground(Color(.secondarySystemGroupedBackground), for: .widget)
            .widgetLanguage()
    }

    /// Every widget is in the language of the app.
    func widgetLanguage() -> some View {
        environment(\.locale, Localizer.shared.locale)
            .environment(\.layoutDirection, Localizer.shared.language.isRightToLeft ? .rightToLeft : .leftToRight)
            // The widgets can't grow, so very large text wouldn't fit.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
