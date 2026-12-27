import SwiftUI

/// The scroll position of the main banner.
struct BannerPageTop: Hashable {}

/// A page with the main banner on top. All tabs apart from Settings look like this.
struct BannerPage<Content: View>: View {
    let name: String
    let photo: String
    let details: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                MainBanner(name: name, photo: photo, details: details)
                    .id(BannerPageTop())
                content
            }
            .frame(maxWidth: .infinity)
        }
        .ignoresSafeArea(edges: .top)
        .clearOfLandscapeMenu()
        .background(Color(.systemBackground))
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        #if targetEnvironment(macCatalyst)
        .withoutTopStrip()
        #endif
    }
}

extension BannerPage where Content == EmptyView {
    init(name: String, photo: String, details: String) {
        self.init(name: name, photo: photo, details: details) { EmptyView() }
    }
}

/// The main banner. Its photo fades into the page background, so it follows the theme.
private struct MainBanner: View {
    let name: String
    let photo: String
    let details: String
    @State private var photoHeight: CGFloat = 240

    var body: some View {
        VStack(spacing: 0) {
            // Full width, with the height capped so it doesn't fill a landscape iPad.
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: photoHeight)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                    photoHeight = min(width / 1.6, 480)
                }
                .overlay {
                    Image(photo)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .overlay(alignment: .bottom) {
                    LinearGradient(
                        colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: photoHeight * 0.45)
                }
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text(name.uppercased())
                    .font(.system(.largeTitle, weight: .black))
                    .scaleEffect(1.25)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
        }
    }
}
