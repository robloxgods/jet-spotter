import SwiftUI

struct UnlimitedView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    UnlimitedHeader()

                    VStack(spacing: 28) {
                        ForEach(UnlimitedCategory.allCases) { category in
                            CategorySection(category: category)
                        }
                    }
                    .frame(maxWidth: 640)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
            }
            .ignoresSafeArea(edges: .top)
            .background(Color(.systemBackground))
            .navigationTitle("Unlimited")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .navigationDestination(for: UnlimitedMode.self) { mode in
                if mode == .expert {
                    ExpertGameView()
                } else {
                    Color(.systemBackground)
                        .navigationTitle(mode.title)
                }
            }
        }
    }
}

/// The main banner. Its photo fades into the page background, so it follows the theme.
private struct UnlimitedHeader: View {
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
                    Image("MenuUnlimited")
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
                Text("UNLIMITED")
                    .font(.system(.largeTitle, weight: .black))
                    .scaleEffect(1.25)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                Text("Go through any amount of aircraft to practice your skills!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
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
}
