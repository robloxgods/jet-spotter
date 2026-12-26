import SwiftUI

struct QuizView: View {
    let game: QuizGame
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private static let padding: CGFloat = 16

    /// Only iPhones are this low, and only in landscape.
    private var isLow: Bool { verticalSizeClass == .compact }

    var body: some View {
        HStack(spacing: 0) {
            // Next to the question, where it stays in place while the answers scroll.
            if isLow, let photo = game.question.photoName {
                QuizPhoto(name: photo)
                    .padding(.leading, 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .id(game.question.id)
                    .transition(.identity)
            }
            questionAndAnswers
                .frame(maxWidth: .infinity)
        }
        .answerBar(for: .quiz(game))
        .background(Color(.systemBackground))
        .navigationTitle("%@: %@".translated(with: QuizMode.gameTitle, game.mode.title))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var questionAndAnswers: some View {
        GeometryReader { space in
            // Only scrolls if the question and its answers don't fit.
            ScrollView {
                PhotoStack(space: space.size.height - 2 * Self.padding) {
                    if !isLow, let photo = game.question.photoName {
                        QuizPhoto(name: photo)
                    }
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
                }
                // A new view for each question, so the glow of the last one is never seen around a new answer.
                .id(game.question.id)
                .transition(.identity)
                .frame(maxWidth: 640)
                .padding(Self.padding)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollPosition($scrollPosition)
            .scrollBounceBehavior(.basedOnSize)
        }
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

/// Only there to look nice, so it is left out for VoiceOver.
private struct QuizPhoto: View {
    let name: String

    var body: some View {
        Image(decorative: name)
            .resizable()
            .scaledToFit()
            .clipShape(.rect(cornerRadius: 14))
    }
}

/// A photo above the question. It gets the height that the rest leaves free, so nothing has to scroll for it.
private struct PhotoStack: Layout {
    /// The height everything should fit into.
    let space: CGFloat

    private static let spacing: CGFloat = 18
    private static let smallestPhoto: CGFloat = 110

    private func sizes(width: CGFloat?, of subviews: Subviews) -> [CGSize] {
        guard let rest = subviews.last?.sizeThatFits(.init(width: width, height: nil)) else { return [] }
        guard subviews.count == 2 else { return [rest] }
        let free = space - rest.height - Self.spacing
        let height = min(max(free, Self.smallestPhoto), space * 0.36)
        return [subviews[0].sizeThatFits(.init(width: width, height: height)), rest]
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = sizes(width: proposal.width, of: subviews)
        return CGSize(
            width: proposal.width ?? sizes.map(\.width).max() ?? 0,
            height: sizes.map(\.height).reduce(0, +) + Self.spacing * CGFloat(max(sizes.count - 1, 0))
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for (subview, size) in zip(subviews, sizes(width: bounds.width, of: subviews)) {
            subview.place(at: CGPoint(x: bounds.midX, y: y), anchor: .top, proposal: .init(size))
            y += size.height + Self.spacing
        }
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
