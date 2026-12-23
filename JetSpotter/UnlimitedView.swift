import SwiftUI

struct UnlimitedView: View {
    @Environment(AppNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.unlimitedPath) {
            BannerPage(
                name: "Unlimited",
                photo: "MenuUnlimited",
                details: "Go through any amount of aircraft to practice your skills!"
            ) {
                VStack(spacing: 28) {
                    ForEach(UnlimitedCategory.allCases) { category in
                        CategorySection(category: category)
                    }
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .navigationDestination(for: UnlimitedMode.self) { mode in
                GuessingGameView(game: .session(for: mode))
            }
        }
    }
}

private struct CategorySection: View {
    let category: UnlimitedCategory
    @State private var isExpanded = true

    var body: some View {
        VStack(spacing: 14) {
            banner

            if isExpanded {
                ForEach(category.modes) { mode in
                    ModeButton(mode: mode)
                }
                .padding(.horizontal, 14)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var banner: some View {
        PhotoCard(photo: category.photo, photoAspectRatio: 2.1) {
            HStack {
                Text(category.title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                // Only the arrow is tappable, not the whole banner.
                Button {
                    withAnimation(.snappy) { isExpanded.toggle() }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.headline)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .frame(width: 44, height: 44)
                        .background(Color(.tertiarySystemFill), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(isExpanded ? "Collapse" : "Expand") \(category.title)")
            }
        }
    }
}

private struct ModeButton: View {
    let mode: UnlimitedMode

    var body: some View {
        NavigationLink(value: mode) {
            PhotoCard(photo: mode.photo, photoAspectRatio: 2.6) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(mode.title)
                        .font(.headline)
                    Text(mode.details)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if !mode.isAvailable {
                        Label("This mode will be added later", systemImage: "clock")
                            .font(.footnote.weight(.semibold))
                            .padding(.top, 3)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .grayscale(mode.isAvailable ? 0 : 1)
            .opacity(mode.isAvailable ? 1 : 0.55)
        }
        .buttonStyle(PressableCardStyle())
        .disabled(!mode.isAvailable)
    }
}

/// A rounded card with a photo on top and text underneath.
private struct PhotoCard<Content: View>: View {
    let photo: String
    let photoAspectRatio: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            CroppedPhoto(name: photo, aspectRatio: photoAspectRatio)
            content
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 22))
        .contentShape(.rect(cornerRadius: 22))
    }
}

private struct CroppedPhoto: View {
    let name: String
    let aspectRatio: CGFloat

    var body: some View {
        Color.clear
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                Image(name)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

#Preview {
    UnlimitedView()
        .environment(AppNavigation())
}
