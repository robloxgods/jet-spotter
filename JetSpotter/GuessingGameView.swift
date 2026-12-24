import SwiftUI

struct GuessingGameView: View {
    let game: GuessingGame
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @State private var isShowingNoConnection = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Only iPhones are this low, and only in landscape.
    private var isLandscapePhone: Bool { verticalSizeClass == .compact }

    var body: some View {
        Group {
            if isLandscapePhone {
                sideBySide
            } else {
                stacked
            }
        }
        .background(Color(.systemBackground))
        .navigationTitle(game.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var stacked: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    photo
                    result
                }
                menus
                mainButton
                GuessGrid(game: game)
            }
            .frame(maxWidth: 720)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition($scrollPosition)
    }

    /// The photo stays in place on the left while the right half scrolls.
    private var sideBySide: some View {
        HStack(spacing: 16) {
            photo
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            ScrollView {
                VStack(spacing: 14) {
                    result
                    menus
                    mainButton
                    GuessGrid(game: game)
                }
                .padding(.vertical, 8)
            }
            .scrollPosition($scrollPosition)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
    }

    private var photo: some View {
        // A new view for each aircraft, so the next photo appears already zoomed in.
        MysteryPhoto(aircraft: game.aircraft, zoom: game.zoom)
            .id(game.aircraft.id)
    }

    @ViewBuilder
    private var result: some View {
        if game.outcome != .playing {
            RoundResult(game: game)
        }
    }

    private func guess() {
        withAnimation(.smooth(duration: 0.7)) { game.submitGuess() }
        switch game.outcome {
        case .won: Haptics.play(.win)
        case .lost: Haptics.play(.loss)
        case .playing: Haptics.play(game.lastGuessFoundSomething ? .somethingCorrect : .nothingCorrect)
        }
    }

    private var menus: some View {
        // Side by side on iPad, two in a row on iPhone where more would be too narrow to read.
        let fields = game.fields
        let perRow = sizeClass == .regular && !isLandscapePhone ? fields.count : 2
        return VStack(spacing: 10) {
            ForEach(Array(stride(from: 0, to: fields.count, by: perRow)), id: \.self) { start in
                HStack(spacing: 10) {
                    ForEach(fields[start..<min(start + perRow, fields.count)]) { menu(for: $0) }
                }
            }
        }
        .disabled(game.outcome != .playing)
    }

    private func menu(for field: GuessField) -> some View {
        GuessMenu(
            field: field,
            options: game.options(for: field),
            variant: game.selection[.variant] ?? "",
            selection: Binding(
                get: { game.selection[field] ?? "" },
                set: {
                    Haptics.play(.selection)
                    game.select($0, for: field)
                }
            )
        )
    }

    @ViewBuilder
    private var mainButton: some View {
        if game.outcome == .playing {
            Button("Guess (\(game.guessesLeft) left)") {
                if game.challenge != nil, Connection.shared.isOffline == true {
                    isShowingNoConnection = true
                } else {
                    guess()
                }
            }
            .buttonStyle(GameButtonStyle())
            .noConnectionAlert(isPresented: $isShowingNoConnection)
        } else if game.challenge != nil {
            Text("The next Daily Challenge starts at midnight UTC.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        } else {
            // Not animated, so the new photo is never seen zooming in from its full view.
            Button("Next Aircraft") {
                Haptics.play(.nextAircraft)
                game.nextRound()
                scrollPosition.scrollTo(edge: .top)
            }
            .buttonStyle(GameButtonStyle())
        }
    }
}

// MARK: - Photo

private struct MysteryPhoto: View {
    let aircraft: Aircraft
    let zoom: Double

    var body: some View {
        if let photo = UIImage(named: aircraft.photoName) {
            Image(uiImage: photo)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .scaleEffect(zoom, anchor: aircraft.zoomCenter)
                .clipShape(.rect(cornerRadius: 16))
                .frame(maxWidth: .infinity, maxHeight: 420)
                .accessibilityLabel("Aircraft to guess")
        }
    }
}

private extension Aircraft {
    /// The spot the photo zooms in on. The plane is in the middle of most photos;
    /// these are the ones where the middle is only sky or ground.
    var zoomCenter: UnitPoint {
        switch id {
        case 4, 22: UnitPoint(x: 0.5, y: 0.72)
        case 24, 101, 123, 142, 149: UnitPoint(x: 0.5, y: 0.64)
        case 32: UnitPoint(x: 0.5, y: 0.84)
        case 106: UnitPoint(x: 0.44, y: 0.28)
        case 116: UnitPoint(x: 0.5, y: 0.31)
        case 126: UnitPoint(x: 0.38, y: 0.48)
        case 133, 213: UnitPoint(x: 0.5, y: 0.62)
        case 139: UnitPoint(x: 0.56, y: 0.69)
        case 140, 145, 207: UnitPoint(x: 0.5, y: 0.67)
        case 172: UnitPoint(x: 0.5, y: 0.58)
        case 206: UnitPoint(x: 0.56, y: 0.62)
        default: .center
        }
    }
}

/// Only shown once the round is over: what it was, and the photo credit.
private struct RoundResult: View {
    let game: GuessingGame
    @State private var isShowingCredit = false

    private var aircraft: Aircraft { game.aircraft }

    private var title: String {
        switch (game.outcome, game.guessesLeft) {
        case (.won, 0): "Correct on your last guess!"
        case (.won, 1): "Correct with 1 guess left!"
        case (.won, let left): "Correct with \(left) guesses left!"
        default: "Out of guesses"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text([aircraft.image.name, aircraft.airline].filter { !$0.isEmpty }.joined(separator: ", "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            Button {
                Haptics.play(.press)
                isShowingCredit = true
            } label: {
                Image(systemName: "camera")
                    .font(.subheadline)
                    .frame(width: 44, height: 44)
                    .background(Color(.tertiarySystemFill), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Photo credit")
            .popover(isPresented: $isShowingCredit) {
                PhotoCredit(source: aircraft.source)
                    .frame(width: 250, alignment: .leading)
                    .padding(16)
                    .presentationCompactAdaptation(.popover)
            }
        }
    }
}

// MARK: - Menus

private struct GuessMenu: View {
    let field: GuessField
    let options: [String]
    /// The chosen variant, for explaining why there are no sub-variants.
    let variant: String
    @Binding var selection: String
    @State private var isShowingInfo = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(field.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            if !options.isEmpty {
                Menu {
                    Picker(field.rawValue, selection: $selection) {
                        ForEach(options, id: \.self) { Text($0).tag($0) }
                    }
                } label: {
                    row(selection, symbol: "chevron.down")
                }
                .buttonStyle(.plain)
                .accessibilityLabel(field.rawValue)
                .accessibilityValue(selection)
            } else {
                row(GuessField.none, symbol: nil)
                    .opacity(0.45)
                    .accessibilityHidden(true)
                    .overlay(alignment: .trailing) { infoButton }
            }
        }
    }

    private var infoButton: some View {
        Button {
            Haptics.play(.press)
            isShowingInfo = true
        } label: {
            Image(systemName: "info.circle")
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Why \(field.rawValue) is grayed out")
        .popover(isPresented: $isShowingInfo) {
            Text("There are no \(field.rawValue.lowercased())s for \(variant).")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 220, alignment: .leading)
                .padding(16)
                .presentationCompactAdaptation(.popover)
        }
    }

    private func row(_ text: String, symbol: String?) -> some View {
        HStack(spacing: 6) {
            Text(text)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if let symbol {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .background(Color(.secondarySystemFill), in: .rect(cornerRadius: 10))
        .contentShape(.rect)
    }
}

// MARK: - Grid

private struct GuessGrid: View {
    let game: GuessingGame

    /// One row for each guess. The answer row only appears after running out of guesses.
    private var rowCount: Int {
        GuessingGame.maxGuesses + (game.outcome == .lost ? 1 : 0)
    }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<rowCount, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(game.fields) { field in
                        GuessBox(field: field, box: game.box(row: row, field))
                    }
                }
            }
        }
    }
}

private struct GuessBox: View {
    let field: GuessField
    let box: GuessingGame.Box

    var body: some View {
        Text(box.text)
            .font(.subheadline.weight(.medium))
            .multilineTextAlignment(.center)
            .lineLimit(3)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .foregroundStyle(foreground)
            .background(background, in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(border, lineWidth: 2)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(box.color == .empty ? "Empty" : "\(field.rawValue): \(box.text), \(meaning)")
    }

    private var background: Color {
        switch box.color {
        case .empty: Color(.tertiarySystemFill)
        case .correct: .gameGreen
        case .wrong: .black
        case .foundEarlier: .gameYellow
        case .neverFound: .gameRed
        }
    }

    private var foreground: Color {
        switch box.color {
        case .empty: .secondary
        case .foundEarlier: .black
        case .correct, .wrong, .neverFound: .white
        }
    }

    private var border: Color {
        switch box.color {
        case .correct: Color(red: 0.30, green: 0.69, blue: 0.50)
        // Keeps black boxes visible on the black background in dark mode.
        case .wrong: Color(white: 0.28)
        default: .clear
        }
    }

    private var meaning: String {
        switch box.color {
        case .empty: ""
        case .correct: "correct"
        case .wrong: "wrong"
        case .foundEarlier: "the answer, guessed right earlier"
        case .neverFound: "the answer, never guessed right"
        }
    }
}

// MARK: - Style

/// The box colors, also shown in the tutorial.
extension Color {
    static let gameGreen = Color(red: 0.14, green: 0.35, blue: 0.25)
    static let gameYellow = Color(red: 0.98, green: 0.80, blue: 0.18)
    static let gameRed = Color(red: 0.76, green: 0.15, blue: 0.15)
}

private struct GameButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            // The same blue as the selected tab.
            .background(Color.accentColor)
            .overlay(alignment: .bottom) {
                Color.black.opacity(0.3).frame(height: 5)
            }
            .clipShape(.rect(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

#Preview {
    NavigationStack { GuessingGameView(game: .session(for: .expert)) }
}
