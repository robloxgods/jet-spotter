import SwiftUI

/// A rounded card with a photo on top and text underneath.
struct PhotoCard<Content: View>: View {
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

/// The card of a game mode. Modes that aren't made yet are grayed out.
struct ModeCard: View {
    let photo: String
    let title: String
    let details: String
    var isAvailable = true

    var body: some View {
        PhotoCard(photo: photo, photoAspectRatio: 2.6) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(details)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !isAvailable {
                    Label("This mode will be added later", systemImage: "clock")
                        .font(.footnote.weight(.semibold))
                        .padding(.top, 3)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .grayscale(isAvailable ? 0 : 1)
        .opacity(isAvailable ? 1 : 0.55)
    }
}

/// A big photo card with an arrow that expands and collapses the cards underneath it.
struct DropDownSection<Content: View>: View {
    let photo: String
    let title: String
    var details: String?
    @ViewBuilder let content: Content
    @State private var isExpanded = true

    var body: some View {
        VStack(spacing: 14) {
            banner

            if isExpanded {
                VStack(spacing: 14) { content }
                    .padding(.horizontal, 14)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var banner: some View {
        PhotoCard(photo: photo, photoAspectRatio: 2.1) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    if let details {
                        Text(details)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                // Only the arrow is tappable, not the whole banner.
                Button {
                    Haptics.play(.press)
                    withAnimation(.snappy) { isExpanded.toggle() }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.headline)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .frame(width: 44, height: 44)
                        .background(Color(.tertiarySystemFill), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(isExpanded ? "Collapse" : "Expand") \(title)")
            }
        }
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

struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}
