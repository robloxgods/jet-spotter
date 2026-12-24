import SwiftUI

struct ImpostorSpotView: View {
    let game: ImpostorGame
    @State private var textHeight: CGFloat = 80
    @AppStorage(ImageZoom.storageKey) private var allowsZoom = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private static let spacing: CGFloat = 12
    private static let buttonHeight: CGFloat = 52

    /// Only iPhones are this low, and only in landscape.
    private var isLandscapePhone: Bool { verticalSizeClass == .compact }

    /// Always on iPad, unless the app is in a narrow window.
    private var isSideBySide: Bool { isLandscapePhone || sizeClass == .regular }

    var body: some View {
        GeometryReader { space in
            // Only scrolls if the photos would get too small to fit everything.
            ScrollView {
                VStack(spacing: Self.spacing) {
                    photos(in: space.size)
                    if isLandscapePhone {
                        HStack(spacing: 16) {
                            text
                            nextButton
                        }
                    } else {
                        text
                        nextButton
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, Self.spacing)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .answerBar(for: .impostor(game))
        .background(Color(.systemBackground))
        .navigationTitle("%@: %@".translated(with: ImpostorMode.gameTitle, game.mode.title))
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Photos

    private func photos(in space: CGSize) -> some View {
        let layout = isSideBySide
            ? AnyLayout(HStackLayout(spacing: Self.spacing))
            : AnyLayout(VStackLayout(spacing: Self.spacing))
        let size = photoSize(in: space)
        return layout {
            ForEach(game.round.planes) { plane in
                PlanePhoto(plane: plane, number: number(of: plane), mark: mark(for: plane), allowsZoom: allowsZoom) {
                    pick(plane)
                }
                    .frame(width: size.width, height: size.height)
            }
        }
    }

    /// As large as possible with everything still on the screen. All photos are shown whole,
    /// and most are one and a half times as wide as they are high.
    private func photoSize(in space: CGSize) -> CGSize {
        let width = max(space.width - 32, 0)
        let below = isLandscapePhone
            ? max(textHeight, Self.buttonHeight) + Self.spacing
            : textHeight + Self.buttonHeight + 2 * Self.spacing
        let height = max(space.height - below - 2 * Self.spacing, 0)
        if isSideBySide {
            let slot = max((width - 2 * Self.spacing) / 3, 0)
            return CGSize(width: slot, height: min(slot / 1.5, max(height, 110)))
        }
        let slot = max((height - 2 * Self.spacing) / 3, 110)
        return CGSize(width: width, height: min(slot, width / 1.5))
    }

    private func number(of plane: Aircraft) -> Int {
        (game.round.planes.firstIndex { $0.id == plane.id } ?? 0) + 1
    }

    private func mark(for plane: Aircraft) -> PlanePhoto.Mark? {
        guard game.isAnswered else { return nil }
        if plane.id == game.round.impostor.id { return .right }
        return .init(isWrongPick: plane.id == game.picked?.id)
    }

    private func pick(_ plane: Aircraft) {
        guard !game.isAnswered else { return }
        withAnimation(.smooth(duration: 0.3)) { game.pick(plane) }
        Haptics.play(game.isCorrect ? .win : .nothingCorrect)
    }

    // MARK: Text and button

    /// The question, and later the answer. Both have three lines, so the photos stay where they are.
    private var text: some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.headline)
            Group {
                Text(game.isAnswered ? "Impostor: %@".translated(with: game.round.impostor.typeName) : "Two of these planes are the same type.".translated)
                Text(game.isAnswered ? "The other two: %@".translated(with: game.round.other.typeName) : hint)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { textHeight = $0 }
    }

    private var hint: String {
        allowsZoom ? "Select the one that isn't!".translated : "Tap the one that isn't!".translated
    }

    private var title: String {
        guard game.isAnswered else { return ImpostorMode.question }
        return game.isCorrect ? "Correct! You found the Impostor!".translated : "Wrong, that wasn't the Impostor".translated
    }

    private var nextButton: some View {
        Button("Next Question".translated) {
            Haptics.play(.nextAircraft)
            game.nextRound()
        }
        .buttonStyle(GameButtonStyle(color: game.isAnswered ? .accentColor : Color(.systemGray)))
        .disabled(!game.isAnswered)
        .frame(maxWidth: 720)
    }
}

private extension Aircraft {
    /// Without the sub-variant, since the two that belong together can have different ones.
    var typeName: String {
        // The variant "ATR 72" already starts with its manufacturer.
        Self.title(of: variant.hasPrefix("\(manufacturer) ") ? variant : "\(manufacturer) \(variant)", by: manufacturer)
    }
}

// MARK: - Photo

/// One of the three photos. It glows green or red once the round is over.
/// Tapping it picks it, or opens it in full screen if "Allow Image Zoom" is on. Then it has a Select button.
private struct PlanePhoto: View {
    enum Mark {
        case right, wrong, none

        init(isWrongPick: Bool) { self = isWrongPick ? .wrong : .none }

        var color: Color {
            switch self {
            case .right: .green
            case .wrong: .red
            case .none: .clear
            }
        }
    }

    let plane: Aircraft
    let number: Int
    /// Nil until the round is over.
    let mark: Mark?
    let allowsZoom: Bool
    let pick: () -> Void
    @Environment(AppNavigation.self) private var navigation: AppNavigation?

    private var color: Color { mark?.color ?? .clear }
    private var title: String { "Plane %@".translated(with: "\(number)") }

    var body: some View {
        Button {
            if allowsZoom {
                Haptics.play(.press)
                navigation?.showInFullScreen(ZoomablePhoto(name: plane.photoName, label: title))
            } else {
                pick()
            }
        } label: {
            Image(plane.photoName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .clipShape(.rect(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14).strokeBorder(color, lineWidth: 5)
                }
                .overlay(alignment: .topTrailing) { badge }
                .shadow(color: color.opacity(0.9), radius: 9)
        }
        .buttonStyle(PressableCardStyle())
        .allowsHitTesting(mark == nil || allowsZoom)
        .accessibilityLabel(title)
        .accessibilityValue(result)
        .overlay(alignment: .bottomTrailing) {
            if mark != nil {
                PhotoCreditButton(source: plane.source)
                    .background(.regularMaterial, in: .circle)
                    // Smaller than elsewhere, to cover less of the plane.
                    .scaleEffect(0.75, anchor: .bottomTrailing)
                    .padding(8)
            } else if allowsZoom {
                selectButton
            }
        }
        .id(plane.id)
        // Not animated, so the glow of the last round is never seen around a new photo.
        .transition(.identity)
    }

    private var selectButton: some View {
        Button(action: pick) {
            Text("Select".translated)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(Color.accentColor, in: .capsule)
                .padding(8)
                .contentShape(.rect)
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityLabel("Select plane %@".translated(with: "\(number)"))
    }

    @ViewBuilder
    private var badge: some View {
        if mark == .right || mark == .wrong {
            Image(systemName: mark == .right ? "checkmark" : "xmark")
                .font(.headline.weight(.black))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(color, in: .circle)
                .padding(12)
                .transition(.scale.combined(with: .opacity))
        }
    }

    private var result: String {
        switch mark {
        case .right: "The Impostor, %@".translated(with: plane.title)
        case .wrong: "Wrong, %@".translated(with: plane.title)
        case .some(.none): plane.title
        case nil: ""
        }
    }
}

#Preview {
    NavigationStack { ImpostorSpotView(game: .session(for: .jets)) }
}
