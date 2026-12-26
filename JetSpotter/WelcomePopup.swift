import SwiftUI

/// Asks to accept the terms when the app is opened for the first time, and again after erasing all data.
@Observable
final class Welcome {
    static let shared = Welcome()
    static let acceptedKey = "hasAcceptedTerms"

    /// While the message that everything was erased is still open.
    var isWaiting = false

    static var isAccepted: Bool { UserDefaults.standard.bool(forKey: acceptedKey) }

    private init() {}
}

extension View {
    /// This isn't a cover like the other popups, since those close when a widget or notification opens a page.
    /// So nothing can close it except for its Accept button.
    func showsWelcome(when isReady: Bool) -> some View {
        modifier(WelcomeModifier(isReady: isReady))
    }
}

private struct WelcomeModifier: ViewModifier {
    let isReady: Bool
    @AppStorage(Welcome.acceptedKey) private var isAccepted = false

    private var isShowing: Bool { isReady && !isAccepted && !Welcome.shared.isWaiting }

    func body(content: Content) -> some View {
        content
            .allowsHitTesting(!isShowing)
            .accessibilityHidden(isShowing)
            .overlay {
                if isShowing {
                    PopupCard {
                        WelcomePopup {
                            isAccepted = true
                            DailyNotifications.askForPermission()
                        }
                    }
                }
            }
    }
}

private struct WelcomePopup: View {
    let accept: () -> Void
    @State private var openDocument: SettingsPage?

    var body: some View {
        // Large text may not fit in landscape, but the buttons always have to.
        ViewThatFits(in: .vertical) {
            text
            ScrollView { text }
        }
        VStack(spacing: 10) {
            PopupButton(SettingsPage.terms.title, .contrast) { openDocument = .terms }
            PopupButton(SettingsPage.privacy.title, .contrast) { openDocument = .privacy }
            PopupButton("Accept".translated, .blue, action: accept)
        }
        .sheet(item: $openDocument) { page in
            NavigationStack {
                LegalView(document: page == .terms ? .terms : .privacy)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done".translated) {
                                Haptics.play(.press)
                                openDocument = nil
                            }
                        }
                    }
            }
            .keepsAppTextSize()
        }
    }

    private var text: some View {
        PopupText(
            title: "Welcome to JetSpotter".translated,
            details: "By Using JetSpotter you agree with the Terms of Service and Privacy Policy".translated
        )
    }
}
