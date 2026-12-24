import SwiftUI

// MARK: - Request

/// The last category of the Statistics page.
struct RequestSection: View {
    private let access = DeveloperAccess.shared
    @State private var isRequesting = false
    @State private var isShowingDisabled = false

    var body: some View {
        Section("Other".translated) {
            HStack {
                Button {
                    Haptics.play(.press)
                    isRequesting = true
                } label: {
                    Text("Request".translated)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .popup(isPresented: $isRequesting) { RequestPopup(close: $0) }

                if access.isOn {
                    Button {
                        Haptics.play(.press)
                        access.turnOff()
                        isShowingDisabled = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                            .frame(width: 44, height: 30)
                            .contentShape(.rect)
                    }
                    .accessibilityLabel("Turn off developer access".translated)
                }
            }
            // Otherwise a tap anywhere in the row presses both.
            .buttonStyle(.borderless)
            .popup(isPresented: $isShowingDisabled) { close in
                PopupText(title: "Success".translated, details: "Developer access was disabled".translated)
                PopupButton("OK".translated, .white, action: close)
            }
        }
    }
}

/// Needs a connection, like restoring data.
private struct RequestPopup: View {
    private enum Step {
        case enterToken, granted, denied
    }

    let close: () -> Void
    @State private var step = Step.enterToken
    @State private var token = ""
    @State private var isOffline = Connection.shared.isOffline == true
    @FocusState private var isTyping: Bool

    var body: some View {
        if isOffline {
            NoConnectionMessage(
                details: "Using this feature requires an internet connection. Check your connection and try again.".translated
            ) {
                // Keeps a token that was already entered.
                if token.isEmpty { close() } else { isOffline = false }
            }
        } else {
            steps
        }
    }

    @ViewBuilder
    private var steps: some View {
        switch step {
        case .enterToken:
            PopupText(title: "Request".translated, details: "Enter request token here".translated)
            PopupCodeField(prompt: "Token".translated, code: $token, isTyping: $isTyping)
            HStack(spacing: 10) {
                PopupButton("Cancel".translated, .white, action: close)
                PopupButton("Continue".translated, .blue, action: checkToken)
                    .disabled(token.isEmpty)
            }
        case .granted:
            PopupText(title: "Success".translated, details: "Developer access granted".translated)
            PopupButton("OK".translated, .white, action: close)
        case .denied:
            PopupText(title: "Error".translated, details: "Nothing was found!".translated)
            PopupButton("OK".translated, .white, action: close)
        }
    }

    private func checkToken() {
        isTyping = false
        isOffline = Connection.shared.isOffline == true
        guard !isOffline else { return }
        step = DeveloperAccess.shared.request(with: token) ? .granted : .denied
    }
}

// MARK: - Statistics

typealias StatisticsNumber = WritableKeyPath<Statistics.Summary, Int>

/// Goes next to a number on the Statistics page. Only shown with developer access.
struct EditButton: View {
    let title: String
    let number: StatisticsNumber
    @State private var isEditing = false

    var body: some View {
        if DeveloperAccess.shared.isOn {
            Button("Edit %@".translated(with: title), systemImage: "pencil") {
                Haptics.play(.press)
                isEditing = true
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .popup(isPresented: $isEditing) { EditPopup(title: title, number: number, close: $0) }
        }
    }
}

private struct EditPopup: View {
    let title: String
    let number: StatisticsNumber
    let close: () -> Void
    @State private var text = ""
    @FocusState private var isTyping: Bool

    private var current: Int { Statistics.shared.summary(on: DailyChallenge.today)[keyPath: number] }
    private var value: Int? { Int(text) }
    private var isTooHigh: Bool { !text.isEmpty && (value ?? .max) > number.highest }

    var body: some View {
        PopupText(title: title, details: "Enter a new number.".translated)
        VStack(alignment: .leading, spacing: 6) {
            TextField(String(current), text: $text)
                .font(.title3.monospacedDigit())
                // The number pad of an iPad would cover the popup.
                .keyboardType(UIDevice.current.userInterfaceIdiom == .pad ? .numbersAndPunctuation : .numberPad)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTyping)
                .padding(12)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 12))
                // That keyboard also has other characters.
                .onChange(of: text) { text = text.filter { "0"..."9" ~= $0 } }
            if isTooHigh {
                Text("The highest number is %@.".translated(with: number.highest.text))
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear { isTyping = true }
        HStack(spacing: 10) {
            PopupButton("Cancel".translated, .white, action: close)
            PopupButton("Save".translated, .blue) {
                if let value { Statistics.shared.set(number, to: value) }
                close()
            }
            .disabled(value == nil || isTooHigh)
        }
    }
}

// A key path can't have a default value, so these fill in what is missing.

extension Dictionary where Value == Int {
    subscript(count key: Key) -> Int {
        get { self[key] ?? 0 }
        set { self[key] = newValue }
    }
}

extension [DailyChallenge.Kind: Statistics.DailySummary] {
    subscript(of kind: DailyChallenge.Kind) -> Statistics.DailySummary {
        get { self[kind] ?? .init() }
        set { self[kind] = newValue }
    }
}

private extension StatisticsNumber {
    /// What fits into a Save Key with everything else, and what the totals can still add up.
    /// Daily challenges are saved as days, so there can't be too many.
    var highest: Int { isDaily ? 16_383 : 1 << 53 - 1 }

    private var isDaily: Bool {
        DailyChallenge.Kind.allCases.contains { kind in
            self == \.daily[of: kind].attempted
                || self == \.daily[of: kind].completed
                || self == \.daily[of: kind].attemptStreak
                || self == \.daily[of: kind].completionStreak
        }
    }
}

extension Statistics {
    /// Other numbers change along where they have to, such as when more challenges were completed
    /// than attempted.
    func set(_ number: StatisticsNumber, to value: Int, on today: Int = DailyChallenge.today) {
        let old = summary(on: today)
        var new = old
        new[keyPath: number] = value

        for mode in ImpostorMode.allCases {
            new.impostorSolved[mode] = min(new.impostorSolved[mode] ?? 0, new.impostorDone[mode] ?? 0)
        }
        for kind in DailyChallenge.Kind.allCases {
            guard let before = old.daily[kind], var daily = new.daily[kind], daily != before else { continue }
            if daily.attempted < before.attempted {
                daily.attemptStreak = min(daily.attemptStreak, daily.attempted)
                daily.completed = min(daily.completed, daily.attempted)
            }
            if daily.attemptStreak < before.attemptStreak {
                daily.completionStreak = min(daily.completionStreak, daily.attemptStreak)
            }
            if daily.completed < before.completed {
                daily.completionStreak = min(daily.completionStreak, daily.completed)
            }
            daily.completed = max(daily.completed, daily.completionStreak)
            daily.attemptStreak = max(daily.attemptStreak, daily.completionStreak)
            daily.attempted = max(daily.attempted, daily.completed, daily.attemptStreak)
            // A loss today would hide the streak.
            if daily.today == .lost, daily.completionStreak > before.completionStreak { daily.today = .attempted }
            new.daily[kind] = daily
        }
        replace(with: new, from: today)
    }
}

// MARK: - Answers

extension View {
    /// Adds a button above a puzzle that shows its answer. Only with developer access.
    func answerBar(for puzzle: Puzzle) -> some View {
        safeAreaInset(edge: .top, spacing: 0) { AnswerBar(puzzle: puzzle) }
    }
}

enum Puzzle {
    case aircraft(GuessingGame)
    case airport(AirportGame)
    case impostor(ImpostorGame)
    case quiz(QuizGame)
}

private struct AnswerBar: View {
    let puzzle: Puzzle
    private let access = DeveloperAccess.shared

    var body: some View {
        if access.isOn {
            let isShown = access.shownAnswer == puzzle.id
            HStack(spacing: 12) {
                Button(isShown ? "Hide Answer".translated : "Show Answer".translated, systemImage: isShown ? "eye.slash" : "eye") {
                    Haptics.play(.press)
                    access.shownAnswer = isShown ? nil : puzzle.id
                }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .fixedSize()
                if isShown {
                    Text(puzzle.answer)
                        .font(.subheadline)
                        .lineLimit(3)
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color(.systemBackground))
        }
    }
}

private extension Puzzle {
    var id: String {
        switch self {
        case .aircraft(let game): "\(game.title) \(game.aircraft.id)"
        case .airport(let game): "\(game.mode) \(game.airport.id)"
        case .impostor(let game): "\(game.mode) \(game.round.planes.map(\.id))"
        case .quiz(let game): "\(game.mode) \(game.question.id)"
        }
    }

    var answer: String {
        switch self {
        case .aircraft(let game):
            game.fields.map { $0.title(of: $0.answer(for: game.aircraft) ?? GuessField.none) }.joinedName
        case .airport(let game):
            game.airport.titleAndCode
        case .impostor(let game):
            "Plane %@, the %@".translated(
                with: "\((game.round.planes.firstIndex { $0.id == game.round.impostor.id } ?? 0) + 1)", game.round.impostor.title
            )
        case .quiz(let game):
            game.question.text(ofOption: QuizGame.rightOption)
        }
    }
}
