import SwiftUI

struct SoundboardView: View {
    @AppStorage(Soundboard.muteKey) private var mutesOnSilent = false
    @Environment(\.scenePhase) private var scenePhase

    /// Between the buttons, and next to them.
    private static let spacing: CGFloat = 22

    var body: some View {
        GeometryReader { space in
            let columns = columns(in: space.size)
            let side = side(of: columns, in: space.size)
            ScrollView {
                VStack(spacing: 16) {
                    if mutesOnSilent { muteMessage }
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(side), spacing: Self.spacing), count: columns),
                        spacing: Self.spacing
                    ) {
                        ForEach(SoundboardSound.allCases) { SoundButton(sound: $0, side: side) }
                    }
                }
                .padding(.horizontal, Self.spacing)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color(.systemBackground))
        .navigationTitle(Soundboard.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: mutesOnSilent) { prepare() }
        // The system may have stopped the sound while the app was in the background.
        .onChange(of: scenePhase) { if scenePhase == .active { prepare() } }
        .onAppear { prepare() }
        .onDisappear { Task { await Soundboard.shared.rest() } }
    }

    private func prepare() {
        Task { await Soundboard.shared.prepare(mutesOnSilent: mutesOnSilent) }
    }

    private var muteMessage: some View {
        Label("The Soundboard is muted while your device is in Silent Mode.".translated, systemImage: "bell.slash.fill")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    /// 24 buttons fill all of these: 3 x 8 on an iPhone, 6 x 4 in landscape, and 4 x 6 on an iPad in portrait.
    private func columns(in space: CGSize) -> Int {
        if space.width < 480 { return 3 }
        return space.width > space.height ? 6 : 4
    }

    /// As wide as possible, but not huge on an iPad.
    private func side(of columns: Int, in space: CGSize) -> CGFloat {
        let room = space.width - Self.spacing * CGFloat(columns + 1)
        return min(max(room / CGFloat(columns), 44), 140)
    }
}

private struct SoundButton: View {
    let sound: SoundboardSound
    let side: CGFloat
    private static let margin: CGFloat = 8
    @ScaledMetric(relativeTo: .headline) private var textSize: CGFloat = 17

    var body: some View {
        Button {
            Haptics.play(.press)
            Task { await Soundboard.shared.play(sound) }
        } label: {
            Text(shownTitle)
                .font(.system(size: fittingSize, weight: .semibold))
                .multilineTextAlignment(.center)
                // Black in the light theme, and white in the dark one.
                .foregroundStyle(Color.primary)
                .padding(Self.margin)
                .frame(width: side, height: side)
                .background(Color.accentColor, in: .rect(cornerRadius: side * 0.2))
                .contentShape(.rect(cornerRadius: side * 0.2))
        }
        .buttonStyle(SoundButtonStyle())
        .accessibilityLabel(sound.title)
    }

    /// Chinese and Japanese could go to the next line in the middle of a word, so the spaces become new lines there.
    private var shownTitle: String {
        let title = sound.title
        let canBreakAnywhere = title.unicodeScalars.contains { (0x3040...0x9FFF).contains($0.value) }
        let font = UIFont.systemFont(ofSize: textSize, weight: .semibold)
        guard canBreakAnywhere, width(of: title, font: font) > side - Self.margin * 2 else { return title }
        return title.replacingOccurrences(of: " ", with: "\n")
    }

    private func width(of text: String, font: UIFont) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: font]).width
    }

    /// Small enough that no word is split over two lines. A bit smaller is fine if the name then fits in two lines.
    private var fittingSize: CGFloat {
        let sizes = stride(from: textSize, through: 8, by: -0.5)
        return sizes.first { $0 >= textSize * 0.75 && fits($0, lines: 2) } ?? sizes.first { fits($0) } ?? 8
    }

    private func fits(_ size: CGFloat, lines: CGFloat = .infinity) -> Bool {
        let font = UIFont.systemFont(ofSize: size, weight: .semibold)
        let title = shownTitle
        let room = side - Self.margin * 2
        let height = (title as NSString).boundingRect(
            with: CGSize(width: room, height: .infinity),
            options: .usesLineFragmentOrigin,
            attributes: [.font: font],
            context: nil
        ).height
        return height <= min(room, font.lineHeight * (lines + 0.5))
            && title.split(whereSeparator: \.isWhitespace).allSatisfy { width(of: String($0), font: font) <= room }
    }
}

private struct SoundButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    NavigationStack { SoundboardView() }
}
