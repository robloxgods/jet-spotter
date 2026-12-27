import SwiftUI

struct SoundboardView: View {
    @AppStorage(Soundboard.muteKey) private var mutesOnSilent = true
    @Environment(\.scenePhase) private var scenePhase
    @State private var isShowingDisclaimer = false
    @AppStorage(Soundboard.disclaimerKey) private var hasSeenDisclaimer = false
    // "Restart on last page" can open this page behind the logo and the welcome popup.
    @Environment(\.hasStarted) private var hasStarted
    @AppStorage(Welcome.acceptedKey) private var hasAcceptedTerms = false

    /// Between the buttons, and next to them.
    private static let spacing: CGFloat = 22

    var body: some View {
        GeometryReader { space in
            let columns = columns(in: space.size)
            let side = side(of: columns, in: space.size)
            ScrollView {
                VStack(spacing: 16) {
                    if mutesOnSilent, !MacVersion.isRunning { muteMessage }
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(side), spacing: Self.spacing), count: columns),
                        spacing: Self.spacing
                    ) {
                        ForEach(SoundboardSound.allCases) { SoundButton(sound: $0, side: side, nameWidth: side + Self.spacing - 6) }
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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Disclaimer".translated, systemImage: "info.circle") {
                    Haptics.play(.press)
                    isShowingDisclaimer = true
                }
                .tint(.primary)
            }
        }
        .popup(isPresented: $isShowingDisclaimer) { close in
            PopupText(
                title: "Disclaimer".translated,
                details: "Please do not play these sounds out loud at an airport or aboard any aircraft.".translated
            )
            PopupButton("OK".translated, .white) {
                hasSeenDisclaimer = true
                close()
            }
        }
        .onChange(of: mutesOnSilent) { prepare() }
        // The system may have stopped the sound while the app was in the background.
        .onChange(of: scenePhase) { if scenePhase == .active { prepare() } }
        .onAppear {
            prepare()
            showDisclaimerOnce()
        }
        .onChange(of: hasStarted && hasAcceptedTerms) { showDisclaimerOnce() }
        .onDisappear { Task { await Soundboard.shared.rest() } }
    }

    /// The first time someone opens this page. The info button shows it again.
    private func showDisclaimerOnce() {
        if hasStarted, hasAcceptedTerms, !hasSeenDisclaimer { isShowingDisclaimer = true }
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
        return min(max(room / CGFloat(columns), 44), 170)
    }
}

/// A Concorde with the number of the sound on it, and the name of the sound underneath.
private struct SoundButton: View {
    let sound: SoundboardSound
    let side: CGFloat
    /// The name can be a bit wider than the plane.
    let nameWidth: CGFloat
    @ScaledMetric(relativeTo: .footnote) private var nameSize: CGFloat = 13

    /// Not much larger than the long names, so the short ones don't look out of place.
    private var largestNameSize: CGFloat { min(nameSize, 16) }

    var body: some View {
        VStack(spacing: 6) {
            Button {
                Haptics.play(.press)
                Task { await Soundboard.shared.play(sound) }
            } label: {
                plane
            }
            .buttonStyle(SoundButtonStyle())
            .accessibilityLabel(sound.title)

            Group {
                if sound == .pullUp {
                    // The names next to it are short, so there is room for the arrowhead.
                    PullUpMenu(name: name(within: nameWidth))
                } else {
                    name(within: nameWidth).accessibilityHidden(true)
                }
            }
            // The same height for every name, so the planes line up.
            .frame(width: side, height: largestNameSize * 1.25)
        }
        // Black in the light theme, and white in the dark one.
        .foregroundStyle(Color.primary)
    }

    private func name(within width: CGFloat) -> some View {
        Text(sound.title)
            .font(Font(nameFont(within: width)))
            .lineLimit(1)
            .fixedSize()
    }

    private var plane: some View {
        Image(.soundboardPlane)
            .resizable()
            .foregroundStyle(Color.accentColor)
            .overlay {
                Text(verbatim: "\(sound.number)")
                    .font(.system(size: side * 0.22, weight: .bold))
                    .fixedSize()
                    // The middle of the body, which is below the middle of the photo.
                    .position(x: side * 0.5, y: height * 0.64)
            }
            // The plane points the same way in every language.
            .environment(\.layoutDirection, .leftToRight)
            .frame(width: side, height: height)
            // The plane is flat, so a bit above and below it counts too.
            .contentShape(Rectangle().inset(by: -6))
    }

    /// The photo is 950 x 376.
    private var height: CGFloat { side * 376 / 950 }

    /// The largest one that keeps the name on one line. Narrow letters are better than tiny ones.
    private func nameFont(within width: CGFloat) -> UIFont {
        let sizes = Array(stride(from: largestNameSize, through: 7, by: -0.5))
        let fonts = sizes.filter { $0 >= 11 }.map { UIFont.systemFont(ofSize: $0, weight: .medium) }
            + sizes.map { UIFont.systemFont(ofSize: $0, weight: .medium, width: .condensed) }
        let name = sound.title as NSString
        return fonts.first { name.size(withAttributes: [.font: $0]).width <= width } ?? fonts[fonts.count - 1]
    }
}

/// The name of Whoop Whoop Pull Up with an arrowhead, which opens a menu with the aircraft its sound can come from.
private struct PullUpMenu<Name: View>: View {
    let name: Name
    @AppStorage(PullUpAircraft.storageKey) private var aircraft = PullUpAircraft.standard

    var body: some View {
        Menu {
            ForEach(PullUpAircraft.allCases) { option in
                // Picking the same one again plays it again.
                Toggle(option.rawValue, isOn: Binding { aircraft == option } set: { _ in choose(option) })
            }
        } label: {
            HStack(spacing: PullUpMenuSize.gap) {
                name
                Image(systemName: "chevron.forward")
                    .font(.system(size: PullUpMenuSize.arrow, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: PullUpMenuSize.arrow)
            }
            // The name is flat, so a bit below it counts too.
            .padding(.bottom, PullUpMenuSize.reach)
            .contentShape(Rectangle())
        }
        .menuOrder(.fixed)
        .fixedSize()
        .padding(.bottom, -PullUpMenuSize.reach)
        .accessibilityLabel(SoundboardSound.pullUp.title)
        .accessibilityValue(aircraft.rawValue)
    }

    private func choose(_ option: PullUpAircraft) {
        aircraft = option
        Task { await Soundboard.shared.play(.pullUp) }
    }
}

private enum PullUpMenuSize {
    static let arrow: CGFloat = 8
    static let gap: CGFloat = 3
    /// How far below the name a tap still counts.
    static let reach: CGFloat = 14
}

/// Gets darker and a bit smaller for as long as it is held down.
private struct SoundButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.15 : 0)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            // Down at once and up slowly, so a quick tap can be seen too.
            .animation(configuration.isPressed ? nil : .easeOut(duration: 0.25), value: configuration.isPressed)
    }
}

#Preview {
    NavigationStack { SoundboardView() }
}
