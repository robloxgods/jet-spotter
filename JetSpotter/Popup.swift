import SwiftUI

extension View {
    /// A popup in the middle of the screen. The alert from iOS can't have white and red buttons.
    /// The content gets a function that closes the popup.
    func popup<Popup: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping (_ close: @escaping () -> Void) -> Popup
    ) -> some View {
        modifier(PopupModifier(isPresented: isPresented, popup: content))
    }
}

private struct PopupModifier<Popup: View>: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var colorScheme
    let popup: (@escaping () -> Void) -> Popup

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: $isPresented) {
            PopupCard { popup(close) }
                .keepsAppTextSize()
                // Follows the page behind it when erasing or restoring changes the theme.
                .environment(\.colorScheme, colorScheme)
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

struct PopupCard<Content: View>: View {
    @ViewBuilder let content: Content
    @State private var isVisible = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            VStack(spacing: 18) { content }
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
}

struct PopupText: View {
    let title: String
    var details: String?

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if let details {
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct PopupButton: View {
    enum Look {
        case white, red, blue
        /// Black in the light theme and white in the dark one.
        case contrast
    }

    let title: String
    let look: Look
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme

    init(_ title: String, _ look: Look, action: @escaping () -> Void) {
        self.title = title
        self.look = look
        self.action = action
    }

    private var fill: Color {
        switch look {
        case .white: .white
        case .red: .red
        case .blue: .blue
        case .contrast: colorScheme == .dark ? .white : .black
        }
    }

    private var hasBlackText: Bool { look == .white || look == .contrast && colorScheme == .dark }

    var body: some View {
        Button {
            Haptics.play(.press)
            action()
        } label: {
            Text(title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 10)
                .foregroundStyle(hasBlackText ? .black : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(fill, in: .rect(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14).strokeBorder(Color(white: 0.5).opacity(0.3), lineWidth: 1)
                }
                .contentShape(.rect)
        }
        .buttonStyle(PressableCardStyle())
        .opacity(isEnabled ? 1 : 0.4)
    }
}

/// For codes made of letters and numbers, such as a Save Key.
struct PopupCodeField: View {
    let prompt: String
    @Binding var code: String
    var isTyping: FocusState<Bool>.Binding

    var body: some View {
        TextField(prompt, text: $code, axis: .vertical)
            .font(.subheadline.monospaced())
            .lineLimit(3...6)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .keyboardType(.asciiCapable)
            .submitLabel(.done)
            .focused(isTyping)
            .padding(12)
            .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 12))
            .onChange(of: code) { old, new in
                // A field with several lines gets a new line from the done key.
                guard new.contains(where: \.isWhitespace) else { return }
                code = new.filter { !$0.isWhitespace }
                if code == old { isTyping.wrappedValue = false }
            }
    }
}
