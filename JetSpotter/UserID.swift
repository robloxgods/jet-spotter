import SwiftUI

/// A random ID, made the first time the app opens. It stays the same until the app is deleted
/// or all data is erased.
enum UserID {
    static let storageKey = "userID"

    static var value: String {
        if let saved = UserDefaults.standard.string(forKey: storageKey) { return saved }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: storageKey)
        return new
    }
}

extension View {
    /// Tapping this shows the small "Copy" menu that iOS also shows for selected text.
    func copyMenu(for text: String) -> some View {
        contentShape(.rect)
            #if targetEnvironment(macCatalyst)
            .overlay { MacCopyMenu(text: text) }
            #else
            .overlay { CopyMenuArea(text: text) }
            #endif
            .accessibilityElement(children: .combine)
            .accessibilityAction(named: "Copy".translated) { UIPasteboard.general.string = text }
    }
}

#if targetEnvironment(macCatalyst)
/// The Mac never opens the menu that iOS shows for selected text, so this is a normal one.
private struct MacCopyMenu: View {
    let text: String

    var body: some View {
        Menu {
            Button("Copy".translated, systemImage: "document.on.document") { UIPasteboard.general.string = text }
        } label: {
            Color.clear.contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
#else
private struct CopyMenuArea: UIViewRepresentable {
    let text: String

    func makeUIView(context: Context) -> CopyMenuView { CopyMenuView() }

    func updateUIView(_ view: CopyMenuView, context: Context) { view.text = text }
}

private final class CopyMenuView: UIView, UIEditMenuInteractionDelegate {
    var text = ""
    private lazy var menu = UIEditMenuInteraction(delegate: self)

    override init(frame: CGRect) {
        super.init(frame: frame)
        addInteraction(menu)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(showMenu)))
    }

    required init?(coder: NSCoder) { fatalError("Only made in code") }

    @objc private func showMenu(_ tap: UITapGestureRecognizer) {
        Haptics.play(.press)
        menu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: tap.location(in: self)))
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        menuFor configuration: UIEditMenuConfiguration,
        suggestedActions: [UIMenuElement]
    ) -> UIMenu? {
        UIMenu(children: [
            UIAction(title: "Copy".translated) { [text] _ in
                UIPasteboard.general.string = text
                Haptics.play(.press)
            },
        ])
    }
}
#endif
