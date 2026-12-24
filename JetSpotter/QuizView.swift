import SwiftUI

struct QuizView: View {
    let game: QuizGame
    @State private var scrollPosition = ScrollPosition(edge: .top)

    var body: some View {
        GeometryReader { space in
            // Only scrolls if the question and its answers don't fit.
            ScrollView {
                VStack(spacing: 12) {
                    Text(game.question.text)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 14)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(game.order, id: \.self) { option in
                        AnswerButton(text: game.question.text(ofOption: option), mark: mark(for: option)) { pick(option) }
                    }
                    nextButton
                        .padding(.top, 14)
                }
                // A new view for each question, so the glow of the last one is never seen around a new answer.
                .id(game.question.id)
                .transition(.identity)
                .frame(maxWidth: 640)
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollPosition($scrollPosition)
            .scrollBounceBehavior(.basedOnSize)
        }
        .answerBar(for: .quiz(game))
        .background(Color(.systemBackground))
        .navigationTitle("%@: %@".translated(with: QuizMode.gameTitle, game.mode.title))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func mark(for option: Int) -> AnswerButton.Mark? {
        guard game.isAnswered else { return nil }
        if option == QuizGame.rightOption { return .right }
        return option == game.picked ? .wrong : .some(.none)
    }

    private func pick(_ option: Int) {
        guard !game.isAnswered else { return }
        withAnimation(.smooth(duration: 0.3)) { game.pick(option) }
        Haptics.play(game.isCorrect ? .win : .nothingCorrect)
    }

    private var nextButton: some View {
        Button("Next Question".translated) {
            Haptics.play(.nextAircraft)
            game.nextQuestion()
            scrollPosition.scrollTo(edge: .top)
        }
        .buttonStyle(GameButtonStyle(color: game.isAnswered ? .accentColor : Color(.systemGray)))
        .disabled(!game.isAnswered)
    }
}

/// One of the choices. After answering, the right one glows green, and a wrong pick red.
private struct AnswerButton: View {
    enum Mark {
        case right, wrong, none

        var color: Color {
            switch self {
            case .right: .green
            case .wrong: .red
            case .none: .clear
            }
        }
    }

    let text: String
    /// Nil until the question is answered.
    let mark: Mark?
    let pick: () -> Void

    private var color: Color { mark?.color ?? .clear }

    var body: some View {
        Button(action: pick) {
            HStack(spacing: 12) {
                Text(text)
                    .font(.body.weight(.medium))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if mark == .right || mark == .wrong {
                    Image(systemName: mark == .right ? "checkmark" : "xmark")
                        .font(.footnote.weight(.black))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(color, in: .circle)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 56)
            .background(color.opacity(0.18), in: .rect(cornerRadius: 14))
            .background {
                // The glow is around the button, not behind its text.
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemBackground))
                    .shadow(color: color.opacity(0.9), radius: 9)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14).strokeBorder(color, lineWidth: 3)
            }
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(PressableCardStyle())
        .allowsHitTesting(mark == nil)
        .accessibilityValue(result)
    }

    private var result: String {
        switch mark {
        case .right: "correct".translated
        case .wrong: "wrong".translated
        case .some(.none), nil: ""
        }
    }
}

#Preview {
    NavigationStack { QuizView(game: .session(for: .casual)) }
}
