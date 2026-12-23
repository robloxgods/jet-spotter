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
