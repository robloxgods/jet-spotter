import SwiftUI

/// The guessing game of an airport mode.
struct AirportGuessView: View {
    let game: AirportGame
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @State private var isConfirmingSkip = false
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        Group {
            // Only iPhones are this low, and only in landscape.
            if verticalSizeClass == .compact {
                sideBySide
            } else {
                stacked
            }
        }
        .background(Color(.systemBackground))
        .navigationTitle(game.mode.title)
        .navigationBarTitleDisplayMode(.inline)
        .skipConfirmation(isPresented: $isConfirmingSkip) {
            withAnimation(.smooth) { game.skip() }
        }
    }

    private var stacked: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    photo
                    result
                }
                controls
                AirportGuessList(game: game)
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
                    controls
                    AirportGuessList(game: game)
                }
                .padding(.vertical, 8)
            }
            .scrollPosition($scrollPosition)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
    }

    private var photo: some View {
        Image(game.airport.photoName(for: game.mode))
            .resizable()
            .aspectRatio(contentMode: .fit)
            .clipShape(.rect(cornerRadius: 16))
            .frame(maxWidth: .infinity, maxHeight: 420)
            .accessibilityLabel("Airport to guess")
            .id(game.airport.id)
    }

    @ViewBuilder
    private var result: some View {
        if game.outcome != .playing {
            AirportResult(game: game)
        }
    }

    @ViewBuilder
    private var controls: some View {
        if game.outcome == .playing {
            AirportMenu(options: game.options, selection: game.selection) { airport in
                Haptics.play(.selection)
                game.select(airport)
            }
            HStack(spacing: 10) {
                Button("Guess", action: guess)
                    .buttonStyle(GameButtonStyle())
                    .disabled(!game.canGuess)
                Button {
                    Haptics.play(.press)
                    isConfirmingSkip = true
                } label: {
                    Image(systemName: "forward.fill")
                }
                .buttonStyle(GameButtonStyle(color: Color(.systemGray)))
                .frame(width: 76)
                .accessibilityLabel("Skip")
            }
        } else {
            Button("Next Airport") {
                Haptics.play(.nextAircraft)
                game.nextRound()
                scrollPosition.scrollTo(edge: .top)
            }
            .buttonStyle(GameButtonStyle())
        }
    }

    private func guess() {
        withAnimation(.smooth) { game.submitGuess() }
        Haptics.play(game.outcome == .won ? .win : .nothingCorrect)
    }
}

// MARK: - Menu

/// The box to pick an airport from. It leaves out the city and country, which would give too much away.
private struct AirportMenu: View {
    let options: [Airport]
    let selection: Airport?
    let pick: (Airport) -> Void
    @State private var isOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Airport")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Button {
                Haptics.play(.press)
                isOpen = true
            } label: {
                MenuBox(text: selection?.nameAndCode ?? "Choose an airport", symbol: "chevron.down")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Airport")
            .accessibilityValue(selection?.nameAndCode ?? "None chosen")
            .popover(isPresented: $isOpen) {
                OptionList(options: options.map(\.nameAndCode), selection: selection?.nameAndCode ?? "") { name in
                    if let airport = options.first(where: { $0.nameAndCode == name }) { pick(airport) }
                    isOpen = false
                }
                .keepsAppTextSize()
                .presentationCompactAdaptation(.popover)
            }
        }
    }
}

// MARK: - Result

/// Only shown once the round is over: which airport it was, and the photo credit.
private struct AirportResult: View {
    let game: AirportGame

    private var airport: Airport { game.airport }

    private var title: String {
        switch (game.outcome, game.guesses.count) {
        case (.skipped, _): "Skipped"
        case (_, 1): "Correct! It took you 1 guess"
        case (_, let count): "Correct! It took you \(count) guesses"
        }
    }

    private var place: String {
        // Some places have the same city and country, such as Singapore.
        let names = airport.city == airport.country ? [airport.city] : [airport.city, airport.country]
        return "\(names.joined(separator: ", ")) (\(airport.iata))"
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(airport.location)
                    .font(.headline)
                Text(place)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            if let source = airport.source(for: game.mode) {
                PhotoCreditButton(source: source)
            }
        }
    }
}

// MARK: - Guesses

/// The guess counter and all guesses, with the latest on top.
private struct AirportGuessList: View {
    let game: AirportGame
    @AppStorage(DistanceUnit.milesKey) private var usesMiles = false

    var body: some View {
        if game.outcome != .skipped {
            VStack(alignment: .leading, spacing: 8) {
                Text("Guesses: \(game.guesses.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                ForEach(Array(game.guesses.enumerated().reversed()), id: \.offset) { _, guess in
                    AirportGuessRow(guess: guess, answer: game.airport, unit: usesMiles ? .miles : .kilometers)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct AirportGuessRow: View {
    let guess: Airport
    let answer: Airport
    let unit: DistanceUnit

    private var isCorrect: Bool { guess.id == answer.id }

    var body: some View {
        let kilometers = guess.kilometers(to: answer)
        let color = isCorrect ? DistanceColor.correct : DistanceColor(kilometers: kilometers)
        HStack(spacing: 8) {
            Text(guess.nameAndCode)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 46)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 8))
            Text(unit.text(forKilometers: kilometers))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 5)
                .frame(width: 92, height: 46)
                .foregroundStyle(color.text)
                .background(color.fill, in: .rect(cornerRadius: 8))
                .overlay {
                    // Keeps the white boxes visible on the white background in light mode.
                    RoundedRectangle(cornerRadius: 8).strokeBorder(Color(white: 0.5).opacity(0.35), lineWidth: 1)
                }
            Text(isCorrect ? "✅" : guess.direction(to: answer).arrow)
                .font(.title2)
                .frame(width: 40, height: 46)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description(for: kilometers))
    }

    private func description(for kilometers: Double) -> String {
        if isCorrect { return "\(guess.nameAndCode), correct" }
        return "\(guess.nameAndCode), \(unit.text(forKilometers: kilometers)) away, go \(guess.direction(to: answer))"
    }
}

/// How warm a guess is: blue is the furthest away, then white, and red is the closest.
private struct DistanceColor {
    let fill: Color
    let text: Color

    static let correct = DistanceColor(fill: .gameGreen, text: .white)

    private init(fill: Color, text: Color) {
        self.fill = fill
        self.text = text
    }

    init(kilometers: Double) {
        // No two places are further apart than 20,000 km. The root gives short distances more of
        // the scale, which puts white at 5,000 km.
        let closeness = 1 - min(kilometers / 20_000, 1).squareRoot()
        let white = SIMD3(1.0, 1.0, 1.0)
        let end = closeness < 0.5 ? SIMD3(0.10, 0.36, 0.90) : SIMD3(0.86, 0.11, 0.11)
        let strength = abs(closeness - 0.5) * 2
        let mix = white + (end - white) * strength
        self.init(fill: Color(red: mix.x, green: mix.y, blue: mix.z), text: strength > 0.55 ? .white : .black)
    }
}

/// Kilometers, unless "Distance in Miles" is on.
enum DistanceUnit {
    static let milesKey = "distanceInMiles"

    case kilometers, miles

    func text(forKilometers kilometers: Double) -> String {
        switch self {
        case .kilometers: "\(kilometers.rounded().formatted(.number.precision(.fractionLength(0)))) km"
        case .miles: "\((kilometers / 1.609344).rounded().formatted(.number.precision(.fractionLength(0)))) mi"
        }
    }
}

// MARK: - Skipping

private extension View {
    func skipConfirmation(isPresented: Binding<Bool>, skip: @escaping () -> Void) -> some View {
        modifier(SkipConfirmation(isPresented: isPresented, skip: skip))
    }
}

/// Asks before skipping. The alert from iOS can't have a white and a red button.
private struct SkipConfirmation: ViewModifier {
    @Binding var isPresented: Bool
    let skip: () -> Void

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $isPresented) {
            SkipQuestion { isConfirmed in
                close()
                if isConfirmed { skip() }
            }
            .keepsAppTextSize()
            .presentationBackground(.clear)
        }
        // It fades in by itself instead of sliding up.
        .transaction(value: isPresented) { $0.disablesAnimations = true }
    }

    private func close() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { isPresented = false }
    }
}

private struct SkipQuestion: View {
    let answer: (Bool) -> Void
    @State private var isVisible = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Text("Are you sure")
                        .font(.title3.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Skipping this question will erase all progress in this airport guess!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    button("Cancel", fill: .white, text: .black, isConfirmed: false)
                    button("Confirm", fill: .red, text: .white, isConfirmed: true)
                }
            }
            .padding(20)
            .frame(maxWidth: 330)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 24))
            .padding(24)
            .scaleEffect(isVisible ? 1 : 0.94)
        }
        .opacity(isVisible ? 1 : 0)
        .onAppear { withAnimation(.smooth(duration: 0.2)) { isVisible = true } }
        .accessibilityAddTraits(.isModal)
    }

    private func button(_ title: String, fill: Color, text: Color, isConfirmed: Bool) -> some View {
        Button {
            Haptics.play(.press)
            answer(isConfirmed)
        } label: {
            Text(title)
                .font(.headline)
                .foregroundStyle(text)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(fill, in: .rect(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14).strokeBorder(Color(white: 0.5).opacity(0.3), lineWidth: 1)
                }
                .contentShape(.rect)
        }
        .buttonStyle(PressableCardStyle())
    }
}

#Preview {
    NavigationStack { AirportGuessView(game: .session(for: .satellite)) }
}
